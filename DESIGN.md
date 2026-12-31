# Design

The visual system for filipecabaco.com. Source of truth is `assets/css/app.css`;
this explains the intent behind it.

## Direction

A lo-fi circuit drawing, in the family of vitro.run and armless: a warm near-black
ground, Space Mono, thin lines, and state shown by brightness. It is quiet on
purpose. The circuit is there because of what the site is: a process per reader, and
posts about systems that pass messages.

Nothing in it is decoration only. A circuit is the outline of its post, a lit point is
a person, and the line behind you lights as you read.

## Theme

Dark is the design and the default. Light is a toggle, saved in `localStorage`, and
the page works without JavaScript because dark is what bare `:root` sets.

## Colour

There is no accent. Every neutral has the same hue (70), and `--lit` is the brightest of
them. Colour appears in two places: highlighted code, at low chroma, and `--error`.

| Token | Role |
|---|---|
| `--paper`, `--paper-2`, `--paper-3` | ground, code blocks, hover |
| `--ink`, `--ink-2`, `--ink-3` | text, secondary text, captions and pads |
| `--rule`, `--rule-2` | row dividers, traces |
| `--lit` | a signal, a reader, the part of the line behind you |

`Blog.Card` holds sRGB equivalents because librsvg cannot parse `oklch()`. If these
change, update those too, and bump `@design` there so old cards are redrawn.

## Typography

**Space Mono** sets titles, navigation, dates and code. **Space Grotesk**, the
proportional face drawn from it, sets anything read at length: a 17-minute article in a
monospace face is tiring. Both are self-hosted from `priv/static/fonts`; `priv/fonts`
holds the files the share card is drawn with.

## Circuits

`Blog.Circuit` draws a post as a chip with one trace per section, each trace as long as
its section. The slug's hash decides where the traces bend. If the bends it asks for
would run one trace into another, the nearest that keep them apart are used instead.
The same drawing appears on the index and on the share card.

On the index every post hangs off one line down the left side.

## Presence

The signature feature. Beside a post, the contents sit on a line with a pad per section.
Your position is the large lit point and the line behind it is lit; other readers are
smaller points. Equal distances on the line are not equal distances on the page, so
`assets/js/hook/read_tag.js` converts every position through the pads.

On a phone the rail scrolls away, so the line moves to the right edge and stays there.

## Motion

Very little. One short length of light runs along the latest post's longest trace and
then rests, in a 14 second loop. Readers slide when they scroll. Under
`prefers-reduced-motion` the light is not shown.
