"use strict";
// Line drawings for the keys, on a 144 x 144 key with the lower part left
// free for the words. build.py makes the list pictures from them too.
module.exports = {
  match: '<path d="M50 30l44 60M94 30l-44 60M44 78l18 14M100 78l-18 14"/>',
  live: '<circle cx="72" cy="60" r="8" fill="#fff"/><path d="M54 78a26 26 0 0 1 0-36M90 78a26 26 0 0 0 0-36M41 91a44 44 0 0 1 0-62M103 91a44 44 0 0 0 0-62"/>',
  hide: '<path d="M34 60q38-40 76 0q-38 40-76 0zM44 92l56-64"/>',
  clip: '<path d="M36 46h72v44h-72zM36 46l68-16M56 41l8 5M78 36l8 10"/><path d="M66 58l16 10l-16 10z" fill="#fff"/>',
  record: '<circle cx="72" cy="60" r="32"/><circle cx="72" cy="60" r="13" fill="#fff"/>',
  mic: '<path d="M60 40a12 12 0 0 1 24 0v18a12 12 0 0 1-24 0zM46 58a26 26 0 0 0 52 0M72 84v12"/>',
  game: '<path d="M38 50h16l20-16v52l-20-16h-16zM88 48a18 18 0 0 1 0 24M98 38a32 32 0 0 1 0 44"/>',
  step: '<path d="M38 62l22 22l46-48"/>',
  starting: '<circle cx="72" cy="60" r="32"/><path d="M72 42v18l14 10"/>',
  gameplay: '<path d="M36 34h72v52h-72zM58 98h28"/><path d="M64 48l20 12l-20 12z" fill="#fff"/>',
  claude: '<path d="M34 34h52v52h-52zM96 34h14v18h-14zM96 64h14v22h-14zM46 50h28M46 62h20"/>',
  both: '<path d="M34 34h28v56h-28zM72 34h38v34h-38zM72 80h38"/>',
  demo: '<path d="M34 34h52v52h-52zM96 34h14v30h-14zM96 76h14"/>',
  tools: '<path d="M34 34h76v52h-76zM54 34v52M66 74v-10M80 74v-24M94 74v-16"/>',
  break: '<path d="M58 38v44M86 38v44"/>',
  ending: '<path d="M46 96v-64h48l-10 16l10 16h-48"/>',
};
