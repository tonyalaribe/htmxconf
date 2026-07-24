run:
	cabal run htmxconf

live-reload:
	ghcid --command 'cabal repl htmxconf' --test ':run Main.main' --warnings

fmt:
	fourmolu -i app
