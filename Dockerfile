FROM haskell:9.12.2-slim-bookworm AS build
WORKDIR /src
COPY htmxconf.cabal cabal.project ./
RUN cabal update && cabal build --only-dependencies
COPY app app
RUN cabal build && cp "$(cabal list-bin htmxconf)" /htmxconf

FROM debian:bookworm-slim
WORKDIR /app
COPY --from=build /htmxconf /usr/local/bin/htmxconf
COPY deck.md ./
COPY static static
COPY assets assets
EXPOSE 8787
CMD ["htmxconf"]
