# Dusk Mono

JetBrains Mono with the Ghostty character variants baked into its default glyph
outlines and carried in the default `calt` feature, plus the complete
[Nerd Fonts](https://github.com/ryanoasis/nerd-fonts) icon set. This supports
applications such as Rex that do not expose OpenType feature tags, sometimes
draw isolated characters without text shaping, and cannot be relied on to fall
back to another font for icons. Keep **Ligatures enabled** in Rex for operator
ligatures.

Features: `ss02 cv03 cv04 cv08 cv14 cv15 cv16 cv18 cv19 cv20 zero`, plus `calt`.
All 16 static faces have distinct Dusk Mono family and PostScript names; original
fonts can remain installed. The family name stays `Dusk Mono` with no
`Nerd Font` suffix, because the icons are part of the font itself.

Source: [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono), commit
`19371302b95d218af43299bce79ddbddd0bc364d`. Icons: Nerd Fonts `v3.5.1`, commit
`b894ea7803af6aade63d60a4381e006098ec9c4d`. The original OFL license and font
credits are preserved. The icon sets keep their own upstream licenses; see the
Nerd Fonts repository for the list. `manifest.json` records source/output hashes
and checks.

## Build

Build in a temporary folder with Python 3 and `brew install fontforge`:

```sh
git clone https://github.com/JetBrains/JetBrainsMono.git /tmp/dusk-mono-source
git -C /tmp/dusk-mono-source checkout 19371302b95d218af43299bce79ddbddd0bc364d

git clone --depth 1 --branch v3.5.1 --filter=blob:none --sparse \
  https://github.com/ryanoasis/nerd-fonts.git /tmp/dusk-mono-patcher
git -C /tmp/dusk-mono-patcher sparse-checkout set --no-cone \
  /font-patcher /src/glyphs /bin/scripts/name_parser /bin/scripts/lib

python3 -m venv /tmp/dusk-mono-venv
/tmp/dusk-mono-venv/bin/pip install fonttools==4.68.0 uharfbuzz==0.57.0

/tmp/dusk-mono-venv/bin/python fonts/dusk-mono/build.py \
  --source-root /tmp/dusk-mono-source --output /tmp/dusk-mono-build
/tmp/dusk-mono-venv/bin/python fonts/dusk-mono/patch.py \
  --patcher-root /tmp/dusk-mono-patcher \
  --input /tmp/dusk-mono-build --output /tmp/dusk-mono-dist
```

`build.py` produces the verified faces with baked alternates. `patch.py` writes
the finished fonts, and takes about four minutes with four parallel jobs.

## How the variants are baked

The builder keeps Unicode mappings and ligature inputs unchanged. It copies the
selected variant's outline and metrics onto each affected base glyph. Private
copies preserve the original base shapes wherever other composite glyphs use
them. This avoids the operator-ligature regressions caused by remapping Unicode
characters directly to alternate glyphs.

Verification covers every original glyph's decomposed outline and metrics,
including the changed base glyphs. It also compares shaped glyph names,
clusters, positions, outlines, and metrics for Unicode characters, every
printable ASCII pair, and representative strings across all 16 faces and six
language settings. Upstream's Dutch language system exposes only `locl`, so
Dutch intentionally gains the baked default shapes while retaining upstream
glyph selection, positioning, and localized substitutions. The verifier checks
that this exception still matches the upstream language-system definition.

## How the icons are added

`patch.py` runs the Nerd Fonts `font-patcher` (`--complete --careful`) on a copy
of each built face, then copies only the added glyphs, their `cmap` entries, and
their Unicode range bits onto the verified face. It does not ship the patcher's
own output, because `fontforge` rewrites the font's tables on save. Grafting
keeps everything the font already had exactly as `build.py` produced it.

The icons match the regular Nerd Font variant, not the `Mono` variant. Each
icon advances exactly one cell, but it is drawn at its natural size and can
overflow into the next cell, so follow an icon with a space. The `Mono` variant
(`--mono`) shrinks every icon to fit one cell, which makes them about a third
smaller.

Verification confirms that `GSUB`, `GPOS`, `GDEF`, hinting tables, and names
are byte-identical, that every original glyph outline, metric, and `cmap`
mapping is unchanged, and that every added icon advances exactly one cell. It
then shapes the same strings as the build check, across all six language
settings, and requires identical glyph names, clusters, positions, and advances
before and after. A sample of icons from the Powerline, Seti, Font Awesome,
Material Design, and Font Logos sets must shape to real glyphs.

## Install

Install the generated `DuskMono-*.ttf` files in `~/Library/Fonts`, then select
**Dusk Mono** in Rex Settings → Terminal → Choose. Select **Light**, **17 pt**
to retain the settings in use when this font was installed. Reverting only
requires selecting the previous JetBrains font; no original font is replaced.
When replacing an earlier build, quit and reopen Rex so its cached glyphs and
shaping results use the updated font files.

Build 3 renames the family from Sahil Mono to Dusk Mono and adds the icon set.
Remove the old `SahilMono-*.ttf` files from `~/Library/Fonts` after switching.
