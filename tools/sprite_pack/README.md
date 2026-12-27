# Ember Guard sprite pack

Art is sized for a 1080p canvas. **Every cell is anchored at its centre.** Frames run left to right; `atlas.json` lists row, frame count and fps.

| Sheet | Cell | Rows |
|---|---|---|
| fire.png (fire_noface.png) | 384 | blaze, steady, low, hurt, extinguish (0.7 s), smoke |
| campfire.png | 384 | back, front, charred back, charred front (one row) |
| shield.png | 192×224 | idle, block |
| creatures.png | 192 | raindrop, its face, storm drop, its face, moth, firefly |
| fx.png | 256 | splash, storm splash, moth burst, steam, firefly catch, shield spark |
| ui.png | 160 | buttons, arrows, ×1 ×2 ×3 ×5 |
| digits.png | 96×128 | 0–9 + × - |

Also: logo.png, panel.png, fuel_frame / fuel_fill / fuel_fill_low, and layered backgrounds (landscape and portrait).

## Drawing (HTML canvas)

```js
const atlas = await (await fetch('atlas.json')).json();
const img = {};
for (const [key, s] of Object.entries(atlas.sheets)) { img[key] = new Image(); img[key].src = s.file; }

// t = seconds since this animation started
function draw(ctx, key, anim, t, x, y, angle = 0, scale = 1) {
  const s = atlas.sheets[key], a = s.anims[anim], w = s.frameWidth, h = s.frameHeight;
  let f = Math.floor(t * a.fps);
  f = a.loop ? f % a.frames : Math.min(f, a.frames - 1);
  ctx.save();
  ctx.translate(x, y);
  ctx.rotate(angle);
  if (Math.cos(angle) < 0) ctx.scale(1, -1);   // keeps highlights on top when facing left
  ctx.drawImage(img[key], (a.col + f) * w, a.row * h, w, h, -w*scale/2, -h*scale/2, w*scale, h*scale);
  ctx.restore();
}

// campfire, back to front
draw(ctx, 'campfire', 'back', 0, cx, cy);
draw(ctx, 'fire', fuel > 66 ? 'blaze' : fuel > 33 ? 'steady' : 'low', t, cx, cy);
draw(ctx, 'campfire', 'front', 0, cx, cy);

// shield at orbit angle a (radians)
draw(ctx, 'shield', 'idle', t, cx + 190*Math.cos(a), cy + 190*Math.sin(a), a);

// drops: the body turns toward the fire, the face stays upright
const heading = Math.atan2(cy - drop.y, cx - drop.x);
draw(ctx, 'creatures', 'raindrop', t, drop.x, drop.y, heading);
draw(ctx, 'creatures', 'raindropFace', t, drop.x, drop.y);
// moth: rotate by heading too.  firefly: never rotate.
```

- At 0 fuel: play `extinguish` once, then loop `smoke` over the charred campfire.
- `hurt` plays once when a threat hits (add `steam` on top for water).
- Fuel bar: draw the frame, then the left `fuel %` of the fill at offset (112, 36) from the frame's top-left.
- `firelight.png`: draw over the background, under the sprites, with `globalAlpha = 0.3 + 0.7 * fuel / 100`.
- The shield art spans about 50 degrees. Match your hit arc to it.

Logo, badges and digits use the Lilita One font (SIL Open Font License).
`source/make_sprites.py` redraws everything if you want other colours or sizes.
