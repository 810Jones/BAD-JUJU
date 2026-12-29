# Putting 2.2 on demo.nsgnetwork.org

Nothing in this repository publishes to that site. Pushing or merging does not change it. Someone (or
an agent) with access to the web server has to copy the files. The game is served from the folder
behind https://demo.nsgnetwork.org/badjuju/. Change only that folder and the Bad Juju entry in
`games.json`. Do not touch badjuju.nsgnetwork.org or the rest of nsgnetwork.org.

1. Get the files. Either unpack `bad-juju-2.2-demo-site.zip` from the project's Library, or build them
   from this branch:

       export SCRATCH="$HOME/badjuju-build/cache"
       tools/web/build.sh "$HOME/badjuju-build/raw"
       python3 -IB tools/web/pack.py "$HOME/badjuju-build/raw" "$HOME/badjuju-build/site" 2.2.0
       python3 -I tools/web/verify.py "$HOME/badjuju-build/raw" "$HOME/badjuju-build/site" > "$HOME/badjuju-build/badjuju.sha256"
       node tools/web/download_test.cjs "$HOME/badjuju-build/raw" "$HOME/badjuju-build/site"

   Use a disk-backed output location. The optional SCRATCH directory keeps Godot
   imports and verified compressed blocks for later releases. Use a dedicated
   directory outside the checkout on Linux with flock and sha256sum. A changed
   file list, asset or Godot version starts a fresh import directory. Omit SCRATCH to
   use disposable imports and compress every block from scratch.
   The import and export log is kept in the raw directory.

   The build stores identical resources once in each pack and groups shared phone
   and desktop files together. Code, scenes and textures have separate download
   boundaries so changes in one group leave the other groups reusable. It compares every payload with the original export,
   then asks Godot to read every path and verify its contents before replacing its
   exported file. A format mismatch or failed check stops the build.

   Use an empty output folder. The packager preserves older blocks in an existing folder.
   Each block has a permanent URL based on its compressed contents. Browsers can reuse
   cached blocks across releases even when the game scripts change.

2. On the server, copy the current `badjuju/` folder somewhere outside the web folder, so it can be put back.
3. Merge the contents of `data-blocks/` into `badjuju/data-blocks/` first. Keep old
   blocks for existing sessions and rollback. Copy the runtime JS files and stage the
   new HTML outside the web folder. Verify the block and JS checksums on the server
   against `badjuju.sha256` before switching. Publish `index.html` last by atomic rename,
   then check the entire list with `sha256sum -c`. Leave `park4.pck`, `index.wasm`,
   `account.html` and the rest alone.
4. In `games.json`, set the Bad Juju entry's version to 2.2.0 and its dates to today.
5. Check: `curl -s https://demo.nsgnetwork.org/badjuju/ | grep 'Version 2.2'` prints a line, and the
   page reaches the menu after pressing Play.

To go back, copy the saved `badjuju/` folder over the new one.

The build has no threads, so it needs no special server settings. The page has no "Player account" link
yet; the page it replaces has one.
