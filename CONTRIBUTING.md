# Contributing

Thanks for taking the time to improve Z-City Sign Light.

## Reporting bugs

Please open an issue with:

- What you did, what you expected, and what happened.
- The full Lua error / stack trace, if there is one.
- Your Z-City version and whether you use the Workshop or a manual install.
- A screenshot or short clip when the bug is visual.

## Pull requests

1. Fork the repository and create a branch.
2. Keep the addon layout intact:
   - Lua goes under `addon/lua/...`
   - Materials go under `addon/materials/...`
   - Anything outside `addon/` is documentation or tooling and is not shipped.
3. Use **Lua 5.1** syntax (Garry's Mod). Run a syntax check before committing:

   ```bash
   luac -p addon/lua/**/*.lua
   ```

   The CI workflow in `.github/workflows/lua.yml` also checks this.
4. Do not add files to `addon/` that gmpublisher's whitelist rejects
   (`README.md`, `.json`, `.py`, etc. must stay outside `addon/`).
5. Test in a Z-City server. The addon depends on Z-City's weapon framework and
   the `models/weapons/zcity/c_m84.mdl` arm model, so a bare sandbox is not
   enough.
6. Keep commits focused and describe the change in the PR.

## Code style

- Tabs for indentation in Lua (see `.editorconfig`).
- Keep server-only code inside `if SERVER then`, client-only code inside
  `if CLIENT then`.
- Do not modify Z-City itself; this repository only contains the addon.

## Assets

Do not commit Z-City or Garry's Mod assets. The addon uses models that ship
with HL2 and Z-City at runtime; only the three weapon icon PNGs are included.
