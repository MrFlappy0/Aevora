# Aevora : instructions Claude

- Règles centrales : `~/.claude/CLAUDE.md`. Elles s'appliquent d'abord.
- Faits, commandes, contrats à préserver, livraison et routage des skills : @PROJECT.md
- Sous-agents : aucun par défaut. Rôles et limites dans PROJECT.md, seulement si l'utilisateur le demande.
- Build et tests : un lot, une fois, via MCP Xcode en fin de lot. Jamais de build et de commit dans la même commande.
- Commits : fichiers du lot seulement, conventional commits, jamais `git add .`. Aucun push, tag, TestFlight ou release sans autorisation explicite.
- Ne jamais toucher : `Delivery/` (lourd), `xcuserdata/`, `graphify-out/`, `.serena/`, `.build/`, `DerivedData/`.
- Site web : `~/.claude/reference/site-web.md`, `website/` est la seule source.
- Déblocage : 2 essais avec une action différente, puis `BLOQUÉ` avec la commande exacte (voir règles centrales).
