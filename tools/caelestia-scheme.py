#!/usr/bin/env python3
"""Ralie OS colour scheme for the upstream Caelestia shell/cli (slate + cyan, locked).

Single source of truth for:
  * the seeded shell state  config/skel/.local/state/caelestia/scheme.json   (read directly by caelestia-shell)
  * a first-class named scheme "ralie" for caelestia-cli                        (so `caelestia scheme set -n ralie`,
    the light/dark toggle and the scheme picker keep working; installed by pkg/ralie-desktop next to the
    upstream schemes in caelestia/data/schemes/ralie/default/{dark,light}.txt)

Usage:
  caelestia-scheme.py --state FILE        write scheme.json (dark)
  caelestia-scheme.py --txt DIR           write DIR/ralie/default/{dark,light}.txt
  caelestia-scheme.py --check FILE        exit 1 if FILE differs from what --state would write
"""
import json, sys

# Every key caelestia-cli 1.1.3 ships in data/schemes/*/*/*.txt (upstream order). Missing keys would leave stale colours.
KEYS = """background onBackground surface surfaceDim surfaceBright surfaceContainerLowest surfaceContainerLow surfaceContainer
surfaceContainerHigh surfaceContainerHighest onSurface surfaceVariant onSurfaceVariant outline outlineVariant inverseSurface
inverseOnSurface shadow scrim surfaceTint primary primaryDim onPrimary primaryContainer onPrimaryContainer inversePrimary
primaryFixed primaryFixedDim onPrimaryFixed onPrimaryFixedVariant secondary secondaryDim onSecondary secondaryContainer
onSecondaryContainer secondaryFixed secondaryFixedDim onSecondaryFixed onSecondaryFixedVariant tertiary tertiaryDim onTertiary
tertiaryContainer onTertiaryContainer tertiaryFixed tertiaryFixedDim onTertiaryFixed onTertiaryFixedVariant error errorDim onError
errorContainer onErrorContainer primaryPaletteKeyColor secondaryPaletteKeyColor tertiaryPaletteKeyColor neutralPaletteKeyColor
neutralVariantPaletteKeyColor errorPaletteKeyColor primary_paletteKeyColor secondary_paletteKeyColor tertiary_paletteKeyColor
neutral_paletteKeyColor neutral_variant_paletteKeyColor term0 term1 term2 term3 term4 term5 term6 term7 term8 term9 term10 term11
term12 term13 term14 term15 rosewater flamingo pink mauve red maroon peach yellow green teal sky sapphire blue lavender klink
klinkSelection kvisited kvisitedSelection knegative knegativeSelection kneutral kneutralSelection kpositive kpositiveSelection text
subtext1 subtext0 overlay2 overlay1 overlay0 surface2 surface1 surface0 base mantle crust success onSuccess successContainer
onSuccessContainer""".split()

# Ralie brand anchors (do not move without updating tests/test-caelestia.sh and docs):
#   background #0f172a (slate-900)   cards #1e293b (slate-800)   accent #38bdf8 (sky-400)   inactive border #334155 (slate-700)
SHARED = dict(
    shadow="000000", scrim="000000",
    primaryFixed="e0f2fe", primaryFixedDim="7dd3fc", onPrimaryFixed="082f49", onPrimaryFixedVariant="075985",
    secondaryFixed="e0f2fe", secondaryFixedDim="bae6fd", onSecondaryFixed="082f49", onSecondaryFixedVariant="0c4a6e",
    tertiaryFixed="ede9fe", tertiaryFixedDim="c4b5fd", onTertiaryFixed="2e1065", onTertiaryFixedVariant="4c1d95",
    primaryPaletteKeyColor="0ea5e9", secondaryPaletteKeyColor="64748b", tertiaryPaletteKeyColor="8b5cf6",
    neutralPaletteKeyColor="64748b", neutralVariantPaletteKeyColor="64748b", errorPaletteKeyColor="ef4444",
    primary_paletteKeyColor="0ea5e9", secondary_paletteKeyColor="64748b", tertiary_paletteKeyColor="8b5cf6",
    neutral_paletteKeyColor="64748b", neutral_variant_paletteKeyColor="64748b",
)
DARK = dict(SHARED,
    background="0f172a", onBackground="e2e8f0", surface="0f172a", surfaceDim="0b1222", surfaceBright="334155",
    surfaceContainerLowest="020617", surfaceContainerLow="131c31", surfaceContainer="1e293b",
    surfaceContainerHigh="273449", surfaceContainerHighest="334155", onSurface="e2e8f0", surfaceVariant="334155",
    onSurfaceVariant="94a3b8", outline="64748b", outlineVariant="334155", inverseSurface="e2e8f0", inverseOnSurface="1e293b",
    surfaceTint="38bdf8",
    primary="38bdf8", primaryDim="0ea5e9", onPrimary="082f49", primaryContainer="075985", onPrimaryContainer="e0f2fe",
    inversePrimary="0369a1",
    secondary="bae6fd", secondaryDim="7dd3fc", onSecondary="0c4a6e", secondaryContainer="334155", onSecondaryContainer="e0f2fe",
    tertiary="c4b5fd", tertiaryDim="a78bfa", onTertiary="2e1065", tertiaryContainer="4c1d95", onTertiaryContainer="ede9fe",
    error="f87171", errorDim="ef4444", onError="450a0a", errorContainer="7f1d1d", onErrorContainer="fee2e2",
    term0="1e293b", term1="f87171", term2="4ade80", term3="facc15", term4="38bdf8", term5="c084fc", term6="22d3ee", term7="cbd5e1",
    term8="475569", term9="fca5a5", term10="86efac", term11="fde047", term12="7dd3fc", term13="d8b4fe", term14="67e8f9", term15="f1f5f9",
    rosewater="fecdd3", flamingo="fda4af", pink="f9a8d4", mauve="c4b5fd", red="f87171", maroon="fb7185", peach="fdba74",
    yellow="fde047", green="86efac", teal="5eead4", sky="7dd3fc", sapphire="38bdf8", blue="60a5fa", lavender="a5b4fc",
    klink="38bdf8", klinkSelection="38bdf8", kvisited="c4b5fd", kvisitedSelection="c4b5fd", knegative="f87171",
    knegativeSelection="f87171", kneutral="fde047", kneutralSelection="fde047", kpositive="4ade80", kpositiveSelection="4ade80",
    text="e2e8f0", subtext1="cbd5e1", subtext0="94a3b8", overlay2="64748b", overlay1="475569", overlay0="334155",
    surface2="334155", surface1="273449", surface0="1e293b", base="0f172a", mantle="0b1222", crust="020617",
    success="4ade80", onSuccess="052e16", successContainer="14532d", onSuccessContainer="dcfce7",
)
LIGHT = dict(SHARED,
    background="f8fafc", onBackground="0f172a", surface="f8fafc", surfaceDim="e2e8f0", surfaceBright="ffffff",
    surfaceContainerLowest="ffffff", surfaceContainerLow="f1f5f9", surfaceContainer="e9eef5",
    surfaceContainerHigh="e2e8f0", surfaceContainerHighest="cbd5e1", onSurface="0f172a", surfaceVariant="e2e8f0",
    onSurfaceVariant="475569", outline="64748b", outlineVariant="cbd5e1", inverseSurface="1e293b", inverseOnSurface="f1f5f9",
    surfaceTint="0284c7",
    primary="0284c7", primaryDim="0369a1", onPrimary="ffffff", primaryContainer="e0f2fe", onPrimaryContainer="0c4a6e",
    inversePrimary="38bdf8",
    secondary="475569", secondaryDim="334155", onSecondary="ffffff", secondaryContainer="e2e8f0", onSecondaryContainer="1e293b",
    tertiary="7c3aed", tertiaryDim="6d28d9", onTertiary="ffffff", tertiaryContainer="ede9fe", onTertiaryContainer="4c1d95",
    error="dc2626", errorDim="b91c1c", onError="ffffff", errorContainer="fee2e2", onErrorContainer="7f1d1d",
    term0="334155", term1="dc2626", term2="16a34a", term3="ca8a04", term4="0284c7", term5="9333ea", term6="0891b2", term7="e2e8f0",
    term8="64748b", term9="ef4444", term10="22c55e", term11="eab308", term12="0ea5e9", term13="a855f7", term14="06b6d4", term15="f8fafc",
    rosewater="be123c", flamingo="e11d48", pink="db2777", mauve="7c3aed", red="dc2626", maroon="be123c", peach="ea580c",
    yellow="ca8a04", green="16a34a", teal="0d9488", sky="0284c7", sapphire="0369a1", blue="2563eb", lavender="4f46e5",
    klink="0284c7", klinkSelection="0284c7", kvisited="7c3aed", kvisitedSelection="7c3aed", knegative="dc2626",
    knegativeSelection="dc2626", kneutral="ca8a04", kneutralSelection="ca8a04", kpositive="16a34a", kpositiveSelection="16a34a",
    text="0f172a", subtext1="334155", subtext0="475569", overlay2="64748b", overlay1="94a3b8", overlay0="cbd5e1",
    surface2="cbd5e1", surface1="e2e8f0", surface0="f1f5f9", base="f8fafc", mantle="f1f5f9", crust="e2e8f0",
    success="16a34a", onSuccess="ffffff", successContainer="dcfce7", onSuccessContainer="14532d",
)

def validate():
    for name, pal in (("dark", DARK), ("light", LIGHT)):
        missing, extra = set(KEYS) - set(pal), set(pal) - set(KEYS)
        bad = [k for k, v in pal.items() if len(v) != 6 or any(c not in "0123456789abcdef" for c in v)]
        if missing or extra or bad:
            sys.exit("caelestia-scheme: %s palette: missing=%s extra=%s bad=%s" % (name, sorted(missing), sorted(extra), bad))

def state_json():
    # same layout caelestia-cli's Scheme.save() writes (no '#', shell adds it)
    return json.dumps({"name": "ralie", "flavour": "default", "mode": "dark", "variant": "tonalspot",
                       "colours": {k: DARK[k] for k in KEYS}}, indent=4) + "\n"

def txt(pal): return "".join("%s %s\n" % (k, pal[k]) for k in KEYS)

def main(a):
    validate()
    if len(a) == 2 and a[0] == "--state":
        open(a[1], "w").write(state_json())
    elif len(a) == 2 and a[0] == "--txt":
        import os
        d = os.path.join(a[1], "ralie", "default"); os.makedirs(d, exist_ok=True)
        for mode, pal in (("dark", DARK), ("light", LIGHT)):
            open(os.path.join(d, mode + ".txt"), "w").write(txt(pal))
    elif len(a) == 2 and a[0] == "--check":
        if open(a[1]).read() != state_json():
            sys.exit("caelestia-scheme: %s is stale; run tools/caelestia-scheme.py --state %s" % (a[1], a[1]))
    else:
        sys.exit(__doc__)

if __name__ == "__main__":
    main(sys.argv[1:])
