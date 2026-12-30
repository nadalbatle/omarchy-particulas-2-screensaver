# Partículas 2.0

A screensaver for [Omarchy](https://omarchy.org) in the spirit of the Amiga demos: 24,000 particles in your theme's accent color follow mathematical formulas, and the figures come out of their movement. The sequel to [Partículas](https://github.com/nadalbatle/omarchy-particulas-screensaver).

![Partículas 2.0](preview.gif)

There are 24 figures: a winding tunnel, times tables on a circle, the Hopf fibration, a twister, nested squares, tesseracts, a Lissajous curve, moiré circles, a Maurer rose, hyperboloids, a De Jong attractor, a twisted torus, logarithmic spirals, a cube of dots, a rosette, the superformula, vibrating strings, an envelope of circles, a Klein bottle, phyllotaxis, a harmonograph, a membrane, a wound torus and spherical harmonics.

Between each figure and the next, the particles rebuild the Omarchy wordmark letter by letter. Every figure gets its own light (copper bars, spotlights, sparks, a radar sweep) and its own distortion at random, and leaves trails behind. The order and the effects change every time.

Everything moves in one vertex shader, so the CPU has next to nothing to do: 2 to 4% of one core on an M1.

It adapts to the computer: it starts at 60 frames a second, counts the frames that really reach the screen, and lowers the trails, the halos and the frame rate if the machine can't keep up. It also fits any display, from portrait to ultrawide, and both dark and light themes.

## What inspired it

The demos people made for the Commodore Amiga in the late eighties and the nineties: small programs that existed only to show what the machine could do, with a few effects, a lot of mathematics and a logo. Several of their classics are here, redone with particles:

- **Copper bars**, the bands of light the Amiga drew by changing a color as the screen was being scanned. Here they sweep across the figures.
- **The twister, the tunnel, the dot cube and the moiré circles**, staples of the genre.
- **The sine scroller**, text riding a wave: that is how the wordmark moves.

The rest comes from mathematics that is beautiful to watch: Hopf's fibration, Klein's bottle, Lissajous curves, Maurer's roses, De Jong's attractor, Gielis's superformula, and the golden angle that arranges the seeds of a sunflower.

The rule was that no figure should imitate a real thing or be drawn beforehand. Each is a formula, and what you see is the shape 24,000 dots leave as they follow it.

## How it is made

- **A formula for each figure.** Given a particle's number and the time, it answers where that particle is. Nothing is stored or simulated from one frame to the next, so the motion is the same at any frame rate.
- **Threads.** Most figures deal the particles into threads, dozens or hundreds of them, and run them along. The lines, folds and crossings you see come from there.
- **All on the GPU.** Each particle is a tiny square in a mesh, and the vertex shader places it. The CPU only passes on the time, the colors and the size of the display.
- **Trails.** Each dot stretches the way it is flying, and up to six echoes redraw the figure as it was a moment ago, the oldest the faintest.
- **Light.** One of six lights at random for each scene, with halos and star glints around whatever it touches. On dark themes light adds up where paths cross.
- **The wordmark.** `letters.png` is not a picture of the word but a table: the color of each pixel encodes the point where one particle belongs.
- **Chance.** One random number, drawn at the start, decides the order of the figures and the effects of each.

The idea and the direction are nadalbatle's; the code was written with [Claude Code](https://claude.com/claude-code).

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
- `Screensaver.qml` loads the compiled `.qsb` files, so run `./build-shaders.sh` after editing a shader.

## Compiled shaders

`particles.vert.qsb` and `particles.frag.qsb` are compiled from the two sources beside them with `qsb 6.12.1`, from Arch's `qt6-shadertools 6.12.1-1`. To check that they match, byte for byte:

```bash
./build-shaders.sh --check
```

Another version of `qsb` may produce different bytes from the same source. The script is only for development; neither the screensaver nor the plugin runs it.

## License

[MIT](LICENSE). The wordmark's shape comes from the logo that ships with Omarchy. This is a community project, not an official Omarchy one.
