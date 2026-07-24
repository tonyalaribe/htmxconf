-- Zero-JS Kahoot clone: markdown deck -> Servant + Lucid + htmx 4 SSE.
-- All interactivity is htmx swaps + 2026 CSS (see static/style.css).
module Main where

import Commonmark qualified as MD
import Control.Concurrent (forkIO, threadDelay)
import Control.Concurrent.STM
import Control.Monad (void, when)
import Control.Monad.IO.Class (liftIO)
import Data.Bool (bool)
import Data.ByteString.Lazy qualified as LBS
import Data.Foldable (for_)
import Data.List (find, findIndex, sortOn)
import Data.Map.Strict (Map)
import Data.Map.Strict qualified as Map
import Data.Maybe (fromMaybe, isJust, isNothing)
import Data.Ord (Down (..))
import Data.Text (Text)
import Data.Text qualified as T
import Data.Text.IO qualified as TIO
import GHC.Generics (Generic)
import Lucid hiding (for_)
import Lucid.Base (makeAttribute)
import Lucid.Htmx
import Lucid.Hyperscript (__)
import Network.Wai qualified as Wai
import Network.Wai.Handler.Warp qualified as Warp
import Servant
import Servant.HTML.Lucid (HTML)
import Servant.Server.Generic (genericServe)
import Servant.Types.SourceT qualified as S
import Text.Read (readMaybe)
import Web.FormUrlEncoded (FromForm)

-- * Deck: blocks split on "---"; a block with "- [ ]"/"- [x]" lines is a

-- question (x = correct, optional "time: N"), anything else is a slide.

data Item = Slide (Html ()) | Question {title :: Text, opts :: [(Bool, Text)], secs :: Int}

parseDeck :: Text -> [Item]
parseDeck = map (item . T.unlines) . filter (any (not . T.null)) . foldr cut [[]] . T.lines
  where
    cut "---" acc = [] : acc
    cut l (h : t) = (l : h) : t
    cut l [] = [[l]]
    item b
        | null optLines = Slide (md b)
        | otherwise = Question heading [("- [x]" `T.isPrefixOf` l, T.strip (T.drop 5 l)) | l <- optLines] (fromMaybe 20 timer)
      where
        ls = map T.stripStart (T.lines b)
        optLines = filter ("- [" `T.isPrefixOf`) ls
        heading = T.strip . T.filter (/= '*') . T.dropWhile (== '#') . fromMaybe "" $ find (not . T.null) ls
        timer = find ("time:" `T.isPrefixOf`) ls >>= readMaybe . T.unpack . T.strip . T.drop 5

md :: Text -> Html ()
md t = either (const (pre_ (toHtml t))) (toHtmlRaw . MD.renderHtml) (MD.commonmark "deck" t :: Either MD.ParseError (MD.Html ()))

-- * Game state (single room, in-memory)

data Phase = Lobby | Showing Int | Answering Int | Revealed Int | Board Int | Podium deriving (Eq)

-- epoch counts phase changes; pending timers no-op once it moves on
data Game = Game {phase :: Phase, players :: Map Text Int, answers :: [(Text, Int)], gains :: Map Text Int, epoch :: Int}

game0 :: Game
game0 = Game Lobby mempty [] mempty 0

data Env = Env {deck :: [Item], game :: TVar Game, bus :: TChan ()}

mutate :: Env -> (Game -> Game) -> Handler (Html ())
mutate env f = mempty <$ liftIO (step env f)

step :: Env -> (Game -> Game) -> IO ()
step env f = do
    changed <- atomically do
        g <- readTVar env.game
        let g' = f g
            g'' = if g'.phase == g.phase then g' else g'{epoch = g.epoch + 1}
        writeTVar env.game g''
        writeTChan env.bus ()
        pure (g''.epoch /= g.epoch)
    when changed (tick env =<< readTVarIO env.game)

-- Kahoot pacing: a question ends on its own timer (or early, when everyone
-- has answered — see the answer route); the reveal auto-advances to the
-- scoreboard. Slides, lobby, and scoreboard stay host-paced.
tick :: Env -> Game -> IO ()
tick env g = case g.phase of
    Answering i | Question{secs} <- env.deck !! i -> after secs
    Revealed _ -> after 5
    _ -> pure ()
  where
    after d = void . forkIO $ do
        threadDelay (d * 1_000_000)
        step env \cur -> if cur.epoch == g.epoch then advance env.deck cur else cur

advance :: [Item] -> Game -> Game
advance deck g = case g.phase of
    Lobby -> fresh (startAt 0)
    Showing i -> fresh (next i)
    Answering i -> score (deck !! i) i g
    Revealed i -> g{phase = Board i} -- keep gains for the scoreboard "+N" chips
    Board i -> fresh (next i)
    Podium -> game0{epoch = g.epoch}
  where
    fresh p = g{phase = p, answers = [], gains = mempty}
    next i = if i + 1 >= length deck then Podium else startAt (i + 1)
    startAt i = case deck !! i of Question{} -> Answering i; _ -> Showing i

-- Earlier correct answers earn more: 1000 - 100*rank, floor 400.
score :: Item -> Int -> Game -> Game
score item i g = g{phase = Revealed i, players = foldr (\(p, n) -> Map.adjust (+ n) p) g.players right, gains = Map.fromList right}
  where
    correct = case item of Question{opts} -> [ix | (ix, (True, _)) <- zip [0 :: Int ..] opts]; _ -> []
    right = [(p, max 400 (1000 - 100 * rank)) | ((p, a), rank) <- zip g.answers [0 ..], a `elem` correct]

-- * Routes

data EventStream

instance Accept EventStream where
    contentType _ = "text/event-stream"

instance MimeRender EventStream LBS.ByteString where
    mimeRender _ = id

newtype JoinForm = JoinForm {name :: Text} deriving stock (Generic)
    deriving anyclass (FromForm)

newtype AnswerForm = AnswerForm {pick :: Int} deriving stock (Generic)
    deriving anyclass (FromForm)

data Routes mode = Routes
    { home :: mode :- Get '[HTML] (Html ())
    , play :: mode :- "play" :> Header "Cookie" Text :> Get '[HTML] (Html ())
    , join :: mode :- "join" :> ReqBody '[FormUrlEncoded] JoinForm :> Post '[HTML] (Headers '[Header "Set-Cookie" Text] (Html ()))
    , answer :: mode :- "answer" :> Header "Cookie" Text :> ReqBody '[FormUrlEncoded] AnswerForm :> Post '[HTML] (Html ())
    , next :: mode :- "next" :> Post '[HTML] (Html ())
    , reset :: mode :- "reset" :> Post '[HTML] (Html ())
    , events :: mode :- "events" :> Capture "role" Text :> Header "Cookie" Text :> StreamGet NoFraming EventStream (SourceIO LBS.ByteString)
    , static :: mode :- "static" :> Raw
    }
    deriving stock (Generic)

main :: IO ()
main = do
    deck <- parseDeck <$> TIO.readFile "deck.md"
    env <- Env deck <$> newTVarIO game0 <*> newBroadcastTChanIO
    putStrLn "https://htmxconf.s.past3.tech (host) — /play (players)"
    -- no-cache so live CSS/sound edits always reach the browser (revalidates, still 304s)
    let noStore app req respond = app req (respond . Wai.mapResponseHeaders \hs -> ("Cache-Control", "no-cache") : filter ((/= "Cache-Control") . fst) hs)
    Warp.run 8787 . noStore . genericServe $
        Routes
            { home = pure . page $ connected "host" Nothing
            , play = \ck -> pure . page $ maybe joinForm (\n -> connected "player" (Just n)) (cookiePlayer =<< ck)
            , join = \(JoinForm raw) -> do
                let n = T.take 20 . T.filter (`notElem` (";,=" :: String)) $ T.strip raw
                _ <- mutate env \g -> g{players = Map.insertWith (const id) n 0 g.players}
                pure $ addHeader ("player=" <> n <> "; Path=/") (connected "player" (Just n))
            , answer = \ck (AnswerForm ix) -> case cookiePlayer =<< ck of
                Nothing -> pure mempty
                Just n -> mutate env \g -> case g.phase of
                    Answering _
                        | isNothing (lookup n g.answers) ->
                            let g' = g{answers = g.answers <> [(n, ix)]}
                             in -- everyone in? end the question early, like Kahoot
                                if length g'.answers >= Map.size g.players then advance env.deck g' else g'
                    _ -> g
            , next = mutate env (advance env.deck)
            , reset = mutate env (const game0)
            , events = sse env
            , static = serveDirectoryWebApp "static"
            }

cookiePlayer :: Text -> Maybe Text
cookiePlayer ck = find (not . T.null) [T.drop 7 c | c <- map T.strip (T.splitOn ";" ck), "player=" `T.isPrefixOf` c]

-- * SSE: every state change re-renders the whole stage per client (host or

-- player) and streams it as an unnamed SSE message; htmx swaps it into the
-- hx-target of the hx-sse:connect element.

sse :: Env -> Text -> Maybe Text -> Handler (SourceIO LBS.ByteString)
sse env role ck = liftIO do
    ch <- atomically (dupTChan env.bus)
    let frame = do
            g <- readTVarIO env.game
            let view = if role == "host" then hostView env.deck g else playerView env.deck g (cookiePlayer =<< ck)
            -- SSE data lines can't contain raw newlines; markdown HTML has them
            pure $ "data: " <> LBS.map (\c -> if c == 10 then 32 else c) (renderBS view) <> "\n\n"
        loop = S.Effect (atomically (readTChan ch) >> (`S.Yield` loop) <$> frame)
    S.fromStepT . (`S.Yield` loop) <$> frame

-- * Views

-- htmx 4's hx-sse:connect isn't in lucid-htmx yet (htmx accepts bare and data- prefixed)
hxSseConnect_ :: Text -> Attribute
hxSseConnect_ = makeAttribute "hx-sse:connect"

btnCls :: Text
btnCls = "bg-white text-neutral-800 font-black rounded px-6 py-3 cursor-pointer hover:scale-105 transition shadow-[inset_0_-4px_0_rgb(0_0_0/0.25)]"

btn :: Attribute
btn = class_ btnCls

-- @starting-style via Tailwind's starting: variant — entrance animation on
-- first render, i.e. on every SSE swap that introduces the element
enter :: Text
enter = "transition-[opacity,translate] duration-500 starting:opacity-0 starting:translate-y-4 "

-- score odometer, all in utilities: transition the registered --num
-- (@property lives in style.css), print it via counter() into ::after
scoreCls :: Text
scoreCls = "[transition:--num_1.6s_ease-out] [counter-reset:n_var(--num)] starting:[--num:0] after:content-[counter(n)] "

page :: Html () -> Html ()
page body = doctypehtml_ do
    head_ do
        meta_ [charset_ "utf-8"]
        meta_ [name_ "viewport", content_ "width=device-width, initial-scale=1"]
        title_ "cssquiz"
        meta_ [name_ "htmx-config", content_ "{\"globalViewTransitions\":true}"]
        mapM_
            (\s -> script_ [src_ s] ("" :: Text))
            [ "https://cdn.jsdelivr.net/npm/htmx.org@4.0.0-beta5/dist/htmx.min.js"
            , "https://cdn.jsdelivr.net/npm/htmx.org@4.0.0-beta5/dist/ext/hx-sse.js"
            , "https://cdn.jsdelivr.net/npm/hyperscript.org@0.9.93"
            , "https://cdn.jsdelivr.net/npm/@tailwindcss/browser@4"
            ]
        link_ [rel_ "stylesheet", href_ "https://fonts.googleapis.com/css2?family=Montserrat:wght@500;700;900&display=swap"]
        link_ [rel_ "stylesheet", href_ "/static/style.css"]
    body_ [class_ "min-h-dvh text-white"] body

-- The one moving part: connect SSE, swap every broadcast into #stage.
connected :: Text -> Maybe Text -> Html ()
connected role name = div_ [hxSseConnect_ ("/events/" <> role), hxTarget_ "#stage", hxSwap_ "innerHTML"] do
    -- named for view transitions: every swap slides the stage (keyframes in style.css)
    div_ [id_ "stage", class_ "[view-transition-name:stage] mx-auto max-w-4xl p-6"] (toHtml ("Connecting as " <> fromMaybe role name <> "…"))

joinForm :: Html ()
joinForm = div_ [class_ "grid min-h-dvh place-items-center"] do
    form_ [hxPost_ "/join", hxTarget_ "body", hxSwap_ "innerHTML", class_ (enter <> "grid gap-4 text-center")] do
        h1_ [class_ "text-4xl font-black"] "Join the quiz"
        -- field-sizing: the input grows with the nickname, no JS
        input_ [type_ "text", name_ "name", placeholder_ "nickname", required_ "", autofocus_, class_ "[field-sizing:content] min-w-[12ch] text-3xl text-center bg-white/10 rounded px-4 py-2"]
        button_ [btn] "Let's go"

-- server-rendered <audio autoplay> in the swapped view = zero-JS sound effects
sfx :: Text -> Bool -> Html ()
sfx name looping = audio_ ([src_ ("/static/" <> name <> ".wav"), makeAttribute "autoplay" ""] <> [makeAttribute "loop" "" | looping]) mempty

qcard :: Text -> Html ()
qcard t = h2_ [class_ "bg-white text-neutral-900 rounded shadow-xl px-8 py-6 text-3xl font-black text-center text-balance"] (toHtml t)

hostView :: [Item] -> Game -> Html ()
hostView deck g = case g.phase of
    Lobby -> do
        sfx "lobby" True
        header_ [class_ "flex items-center justify-between"] do
            div_ [class_ "bg-white text-neutral-900 rounded shadow-xl px-8 py-4"] do
                p_ [class_ "text-sm font-bold uppercase tracking-wide opacity-60"] "Join at"
                h1_ [class_ "text-4xl font-black"] "htmxconf.s.past3.tech/play"
            div_ [class_ "flex items-center gap-4"] $
                div_ [class_ "size-16 rounded-full bg-white/15 grid place-items-center text-2xl font-black"] (toHtml (tshow (Map.size g.players)))
        div_ [class_ "mt-10 grid place-items-center"] $
            a_ [href_ "/play", target_ "_blank", class_ "bg-white rounded shadow-xl p-6"] $
                img_ [src_ "/static/qr-play.svg", alt_ "QR code to join", class_ "size-80 max-w-none"]
        -- @starting-style pops each chip in as players join (each SSE swap re-renders)
        div_ [class_ "mt-12 flex flex-wrap justify-center gap-3"] $
            mapM_ (span_ [class_ (enter <> "bg-white/15 rounded px-5 py-2 text-xl font-black shadow-md")] . toHtml) (Map.keys g.players)
        nextBtn (if Map.null g.players then "Waiting for players…" else "Start")
    Showing i -> do
        div_ [class_ "slide"] (case deck !! i of Slide h -> h; _ -> mempty)
        nextBtn "Next"
    Answering i -> withQ deck i \Question{title, opts, secs} -> do
        sfx "question" True
        qcard title
        -- typed attr(): the shrinking Kahoot timebar reads data-secs (::before in style.css)
        div_ [class_ "timebar mt-6 h-4 rounded-full bg-white/20 overflow-hidden", data_ "secs" (tshow secs)] mempty
        div_ [class_ "flex items-center justify-between my-6"] do
            div_ [class_ "pie w-28 aspect-square rounded-full", data_ "secs" (tshow secs)] mempty
            div_ [class_ "text-center"] do
                div_ [class_ "size-20 mx-auto rounded-full bg-white/15 grid place-items-center text-3xl font-black"] (toHtml (tshow (length g.answers)))
                p_ [class_ "mt-1 font-bold opacity-70"] "answers"
        answerGrid True opts False (const 0)
    Revealed i -> withQ deck i \Question{title, opts} -> do
        sfx "reveal" False
        qcard title
        answerGrid True opts True \ix -> length (filter ((== ix) . snd) g.answers)
    Board _ -> do
        h2_ [class_ "text-5xl font-black text-center"] "Scoreboard"
        boardRows g (take 5 (ranked g))
        nextBtn "Next"
    Podium -> do
        sfx "podium" False
        h2_ [class_ "text-5xl font-black text-center"] "Podium"
        podium g
        boardRows g (drop 3 (ranked g))
        details_ [class_ "review mt-10"] do
            summary_ [class_ "cursor-pointer font-extrabold text-xl"] "Question review"
            for_ deck \case
                Question{title, opts} -> p_ $ toHtml (title <> " → " <> T.intercalate ", " [t | (True, t) <- opts])
                _ -> mempty
        -- CSS carousel: browser-generated arrows + dot markers (pseudo-elements
        -- in style.css), scroll timeline + progress bar wired inline
        section_ [class_ "[timeline-scope:--deck] mt-10 grid gap-2"] do
            div_ [class_ "h-1.5 rounded-full bg-white origin-left [animation:grow_linear_both] [animation-timeline:--deck]"] mempty
            div_ [class_ "recap [anchor-name:--recap] [scroll-timeline:--deck_x] [scroll-marker-group:after] [scrollbar-width:none] flex gap-8 overflow-x-auto snap-x snap-mandatory"] $
                mapM_ (div_ [class_ "slide shrink-0 basis-full snap-center"]) [h | Slide h <- deck]
        nextBtn "Play again"

playerView :: [Item] -> Game -> Maybe Text -> Html ()
playerView deck g mname = case (mname, g.phase) of
    (Nothing, _) -> joinForm
    -- stale cookie from a past game / server restart: not in this game -> rejoin
    (Just n, _) | Map.notMember n g.players -> joinForm
    (Just n, Lobby) -> center do
        h1_ [class_ (enter <> "text-4xl font-black")] (toHtml ("You're in, " <> n <> "!"))
        p_ [class_ "opacity-70"] "Watch the big screen."
    (Just _, Showing _) -> center $ p_ [class_ "text-3xl opacity-70"] "👀 Look up!"
    (Just n, Answering i) -> withQ deck i \case
        Question{opts, secs}
            | isJust (lookup n g.answers) -> center $ p_ [class_ (enter <> "text-3xl")] "Answer locked in ⚡"
            | otherwise -> do
                div_ [class_ "timebar my-4 h-4 rounded-full bg-white/20 overflow-hidden", data_ "secs" (tshow secs)] mempty
                -- radios + :has() do selection styling; htmx posts on change
                form_ [hxPost_ "/answer", hxTrigger_ "change", hxSwap_ "none"] $
                    answerGrid False opts False (const 0)
        _ -> mempty
    (Just n, Revealed i) -> withQ deck i \Question{opts} -> center do
        let ok = maybe False (fst . (opts !!)) (lookup n g.answers)
        sfx (if ok then "correct" else "wrong") False
        div_ [class_ (enter <> "text-center rounded px-10 py-8 shadow-xl " <> if ok then "bg-emerald-600" else "bg-rose-700")] do
            h1_ [class_ "text-5xl font-black"] (if ok then "Correct! 🎉" else "Not quite 😅")
            -- @property + counter(): the score counts up, no rAF loop
            p_ [class_ (scoreCls <> "text-3xl mt-2"), style_ ("--num:" <> tshow (Map.findWithDefault 0 n g.gains))] "+"
    (Just n, Board _) -> center $ div_ [class_ (enter <> "text-center")] do
        p_ [class_ "text-6xl font-black"] (toHtml (ordinal (rankOf n g)))
        p_ [class_ (scoreCls <> "text-3xl mt-2"), style_ ("--num:" <> tshow (Map.findWithDefault 0 n g.players))] ""
        p_ [class_ "opacity-70 mt-1"] "points"
    (Just n, Podium) -> center $ div_ [class_ (enter <> "text-center")] do
        p_ [class_ "text-2xl opacity-70"] "You finished"
        p_ [class_ "text-7xl font-black"] (toHtml (ordinal (rankOf n g)))
        p_ [class_ "mt-4 opacity-70"] (toHtml ("Thanks for playing, " <> n))
  where
    center = div_ [class_ "grid min-h-[70dvh] place-items-center text-center"]

ranked :: Game -> [(Text, Int)]
ranked g = sortOn (Down . snd) (Map.toList g.players)

rankOf :: Text -> Game -> Int
rankOf n g = maybe 0 (+ 1) (findIndex ((== n) . fst) (ranked g))

ordinal :: Int -> Text
ordinal n =
    tshow n <> case n `mod` 100 of
        x | x `elem` [11, 12, 13 :: Int] -> "th"
        _ -> case n `mod` 10 of 1 -> "st"; 2 -> "nd"; 3 -> "rd"; _ -> "th"

withQ :: [Item] -> Int -> (Item -> Html ()) -> Html ()
withQ deck i f = case deck !! i of q@Question{} -> f q; _ -> mempty

-- The 4 tiles. State is carried in CSS custom props / data attrs; the CSS
-- (if(), :has(), sibling-index(), typed attr(), style queries) does the rest.
-- labels=False renders icon-only tiles (the players' phones — the option text
-- is up on the shared screen, Kahoot-style); True shows the text (host screen).
answerGrid :: Bool -> [(Bool, Text)] -> Bool -> (Int -> Int) -> Html ()
answerGrid labels opts revealed countOf =
    div_ [class_ "answers [container-name:quiz] mt-6 grid grid-cols-2 gap-4", style_ ("--phase:" <> bool "answer" "reveal" revealed)] do
        for_ (zip [0 ..] opts) \(ix, (correct, t)) ->
            label_
                [ class_ ("tile relative flex items-center gap-4 min-h-28 p-6 cursor-pointer rounded shadow-[inset_0_-6px_0_rgb(0_0_0/0.25)] [text-shadow:0_1px_3px_rgb(0_0_0/0.4)] " <> bool "justify-center" "" labels)
                , style_ $
                    ("anchor-name:--t" <> tshow ix)
                        <> (if revealed then ";--state:" <> bool "wrong" "correct" correct else "")
                ]
                do
                    input_ [type_ "radio", name_ "pick", value_ (tshow ix), class_ "sr-only"]
                    when labels $ span_ [class_ "text-2xl font-bold flex-1"] (toHtml t)
                    when revealed $
                        let c = tshow (countOf ix)
                         in div_ [class_ "count-bar bg-white/25 rounded-full px-2.5 font-black", data_ "n" c, data_ "total" (tshow total)] (toHtml c)
        -- anchored "% picked" badges: position-anchor pins each to its tile
        when revealed $
            for_ (zip [0 ..] opts) \(ix, _) ->
                -- anchor positioning, all inline: pin to the tile, flip at viewport edges
                div_ [class_ "fixed [position-area:block-start_span-inline-end] [position-try-fallbacks:flip-block] m-1.5 bg-white text-neutral-900 font-black rounded px-2.5 py-1", style_ ("position-anchor:--t" <> tshow ix)] $
                    toHtml (tshow (if total == 0 then 0 else 100 * countOf ix `div` total) <> "%")
  where
    total = sum (map countOf [0 .. length opts - 1])

-- Kahoot-style top-3 columns: silver | gold | bronze
podium :: Game -> Html ()
podium g =
    div_ [class_ "flex items-end justify-center gap-5 mt-12"] $
        for_ [(2 :: Int, "bg-slate-300", "h-36"), (1, "bg-amber-400", "h-56"), (3, "bg-amber-600", "h-28")] \(place, color, ht) ->
            for_ (take 1 (drop (place - 1) (ranked g))) \(n, pts) ->
                div_ [class_ (enter <> "text-center w-48")] do
                    p_ [class_ "text-2xl font-black truncate"] (toHtml n)
                    p_ [class_ (scoreCls <> "font-bold opacity-80"), style_ ("--num:" <> tshow pts)] ""
                    div_ [class_ (color <> " " <> ht <> " mt-2 rounded-t shadow-xl grid justify-center pt-3 text-neutral-900 text-5xl font-black")] (toHtml (tshow place))

boardRows :: Game -> [(Text, Int)] -> Html ()
boardRows g rows =
    -- reading-flow: tab order follows visual order after reorders
    ol_ [class_ "[reading-flow:grid-rows] mt-8 grid gap-3 max-w-3xl mx-auto"] $
        for_ rows \(n, pts) ->
            -- view-transition-name per row: htmx swaps FLIP-animate reorders;
            -- rows also rise in on a scroll-driven view() timeline
            li_ [class_ "[animation:rise_linear_both] [animation-timeline:view()] [animation-range:entry_0%_cover_30%] flex items-center gap-4 bg-black/25 rounded-lg pl-4 pr-3 py-3 shadow-lg", style_ ("view-transition-name: p-" <> T.filter (/= ' ') n)] do
                span_ [class_ "grid place-items-center size-10 rounded-full bg-white/15 text-xl font-black shrink-0"] (toHtml (tshow (rankOf n g)))
                span_ [class_ "flex-1 text-2xl font-bold truncate"] (toHtml n)
                for_ (Map.lookup n g.gains) \gn ->
                    span_ [class_ (enter <> "text-emerald-300 text-lg font-black")] (toHtml ("+" <> tshow gn))
                span_ [class_ (scoreCls <> "bg-white text-neutral-900 rounded-full px-4 py-1 text-xl font-black tabular-nums"), style_ ("--num:" <> tshow pts)] ""

-- hx-post directly on the button (triggers on click) — no form-submit involved
nextBtn :: Text -> Html ()
nextBtn t = button_ [hxPost_ "/next", hxSwap_ "none", class_ (btnCls <> " mt-10")] (toHtml t)

tshow :: (Show a) => a -> Text
tshow = T.pack . show
