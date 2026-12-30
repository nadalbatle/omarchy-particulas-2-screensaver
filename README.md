# Partículas 2.0

A screensaver for [Omarchy](https://omarchy.org) in the spirit of the Amiga demos: 24,000 particles in your theme's accent color follow mathematical formulas, and the figures come out of their movement. The sequel to [Partículas](https://github.com/nadalbatle/omarchy-particulas-screensaver).

![Partículas 2.0](preview.gif)

There are 24 figures: a winding tunnel, times tables on a circle, the Hopf fibration, a twister, nested squares, tesseracts, a Lissajous curve, moiré circles, a Maurer rose, hyperboloids, a De Jong attractor, a twisted torus, logarithmic spirals, a cube of dots, a rosette, the superformula, vibrating strings, an envelope of circles, a Klein bottle, phyllotaxis, a harmonograph, a membrane, a wound torus and spherical harmonics.

Between each figure and the next, the particles rebuild the Omarchy wordmark letter by letter. Every figure gets its own light (copper bars, spotlights, sparks, a radar sweep) and its own distortion at random, and leaves trails behind. The order and the effects change every time.

Everything moves in one vertex shader, so the CPU has next to nothing to do: 2 to 4% of one core on an M1.

It adapts to the computer: it starts at 60 frames a second, counts the frames that really reach the screen, and lowers the trails, the halos and the frame rate if the machine can't keep up. It also fits any display, from portrait to ultrawide, and both dark and light themes.

## Install as your screensaver (recommended)

This makes it the screensaver Omarchy shows when the computer is idle, and shows it right away:

```bash
omarchy screensaver install https://github.com/nadalbatle/omarchy-particulas-2-screensaver
```

It is then under Appearance > Screensaver with the others. To remove it:

```bash
omarchy screensaver remove particulas-2
```

## Install as a shell plugin

The plugin only shows the particles when you ask. It does not change your idle screensaver, and it writes no configuration of its own.

```bash
omarchy plugin add https://github.com/nadalbatle/omarchy-particulas-2-screensaver --enable
omarchy-shell shell summon io.github.nadalbatle.particulas-2 '{}'
```

Any key, click, scroll or mouse movement dismisses it. To remove it:

```bash
omarchy plugin remove io.github.nadalbatle.particulas-2
```

## Dependencies

None beyond Omarchy itself. It makes no network requests. The plugin runs one command, `omarchy-theme-color --all`, to read the current theme's colors.

## Changing it

- The figures are in `figure()` in `particles.vert`, one branch each; the distortions are in `bend()` and the lights in `glow()`.
- `letters.png` holds the point each particle flies to in the wordmark, one pixel per particle.
- `Screensaver.qml` loads the compiled `.qsb` files, so run `./build-shaders.sh` after editing a shader.

## Compiled shaders

`particles.vert.qsb` and `particles.frag.qsb` are compiled from the two sources beside them with `qsb 6.12.1`, from Arch's `qt6-shadertools 6.12.1-1`. To check that they match, byte for byte:

```bash
./build-shaders.sh --check
```

Another version of `qsb` may produce different bytes from the same source. The script is only for development; neither the screensaver nor the plugin runs it.

## License

[MIT](LICENSE). The wordmark's shape comes from the logo that ships with Omarchy. This is a community project, not an official Omarchy one.
