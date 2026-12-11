---
name: chrome-text
description: Metallic liquid chrome text effect (chrome rim, gel fill, glow, sparkles, shine sweep) built from layered SVG strokes and filters.
metadata:
  tags: text, title, chrome, metallic, liquid, glow, sparkle, svg-filter
---

# Liquid chrome text

A glossy title made of a mirror-chrome rim around a pale-blue "liquid gel" fill, with a soft white glow, an oil-slick edge, a shine that sweeps across, and twinkling four-point sparkles. It works best for logo reveals, intros and thumbnails on a dark background.

It is plain SVG, so it renders deterministically in Remotion and needs no WebGL.

## How it is built

The word is defined once in `<defs>` and drawn several times with `<use>`. Each copy is one layer.
An SVG stroke is centered on the glyph outline, so draw layers **from the widest stroke to the fill**: the fill covers the inner half of every stroke, and only the outer halves stay visible as rings.

| Layer             | How                                                                                       |
| ----------------- | ----------------------------------------------------------------------------------------- |
| Glow              | Wide white stroke + `feGaussianBlur`, low opacity                                         |
| Dark separator    | Near-black stroke, slightly wider than the rim                                            |
| Chrome rim        | Stroke with a vertical gradient of hard light/dark bands (a reflected horizon)            |
| Groove            | Thinner dark gradient stroke, so the rim reads as a bevel                                 |
| Inner highlight   | Hairline near-white stroke                                                                |
| Liquid gel fill   | Pale blue gradient + filter: `feTurbulence` ripples, inner shadow, `feSpecularLighting`   |
| Oil-slick edge    | Hairline rainbow-gradient stroke, `mix-blend-mode: screen`                                |
| Shine sweep       | Rim-width stroke with a narrow white gradient band whose position follows the frame       |
| Sparkles          | Thin four-point stars + radial halo, scale driven by `Math.sin()` of the frame            |

The arch comes from `<textPath>` on a quadratic curve. Set `arch={0}` for straight text.

## Component

Use a heavy, condensed display font. Load it with `@remotion/google-fonts` (see [google-fonts.md](google-fonts.md)):

```bash
npx remotion add @remotion/google-fonts
```

```tsx
import React, {useId} from 'react';
import {loadFont} from '@remotion/google-fonts/Anton';
import {
	AbsoluteFill,
	Easing,
	interpolate,
	useCurrentFrame,
	useVideoConfig,
} from 'remotion';

const {fontFamily} = loadFont('normal', {weights: ['400'], subsets: ['latin']});

const Sparkle: React.FC<{
	x: number;
	y: number;
	size: number;
	phase: number;
	haloId: string;
}> = ({x, y, size, phase, haloId}) => {
	const frame = useCurrentFrame();
	const {fps} = useVideoConfig();
	// Deterministic twinkle: derived from the frame only, never Math.random().
	const twinkle = 0.7 + 0.3 * Math.sin((frame / fps) * Math.PI * 1.2 + phase);
	const s = size * twinkle;
	// A four-point star with very thin rays, like a lens flare.
	const ray = (len: number, w: number) =>
		`M0 ${-len} Q${w} ${-w} ${len} 0 Q${w} ${w} 0 ${len} Q${-w} ${w} ${-len} 0 Q${-w} ${-w} 0 ${-len}Z`;
	return (
		<g
			transform={`translate(${x} ${y}) rotate(${phase * 7})`}
			style={{mixBlendMode: 'screen'}}
		>
			<circle r={s * 0.55} fill={`url(#${haloId})`} />
			<path d={ray(s, s * 0.035)} fill="white" />
			<path d={ray(s * 0.45, s * 0.03)} fill="white" opacity={0.6} transform="rotate(45)" />
			<circle r={s * 0.045} fill="white" />
		</g>
	);
};

export const ChromeText: React.FC<{
	text: string;
	fontSize?: number;
	arch?: number;
}> = ({text, fontSize = 300, arch = 80}) => {
	const frame = useCurrentFrame();
	const {fps, width, height} = useVideoConfig();
	// SVG ids are document-global: make them unique per instance.
	const id = useId().replace(/:/g, '');
	const ref = (name: string) => `url(#${id}-${name})`;

	const cx = width / 2;
	const baseline = height / 2 + fontSize * 0.35;
	const span = width * 0.42;

	return (
		<AbsoluteFill
			style={{
				background:
					'radial-gradient(ellipse at 50% 45%, #1b2433 0%, #0b0f17 55%, #05070b 100%)',
			}}
		>
			<svg width={width} height={height} viewBox={`0 0 ${width} ${height}`}>
				<defs>
					{/* Arch: a quadratic curve the text sits on. arch=0 gives a straight line. */}
					<path
						id={`${id}-arc`}
						d={`M${cx - span} ${baseline + arch} Q${cx} ${baseline - arch} ${cx + span} ${baseline + arch}`}
					/>
					<text
						id={`${id}-word`}
						fontFamily={fontFamily}
						fontSize={fontSize}
						letterSpacing={fontSize * 0.04}
						textAnchor="middle"
						strokeLinejoin="round"
					>
						<textPath href={`#${id}-arc`} startOffset="50%">
							{text}
						</textPath>
					</text>

					{/* Chrome: hard alternating light/dark bands, like a reflected horizon. */}
					<linearGradient id={`${id}-chrome`} x1="0" y1="0" x2="0" y2="1">
						<stop offset="0" stopColor="#ffffff" />
						<stop offset="0.22" stopColor="#c9d1dc" />
						<stop offset="0.38" stopColor="#3b4250" />
						<stop offset="0.48" stopColor="#ffffff" />
						<stop offset="0.6" stopColor="#8a93a3" />
						<stop offset="0.78" stopColor="#1a1e26" />
						<stop offset="0.9" stopColor="#e9eef5" />
						<stop offset="1" stopColor="#ffffff" />
					</linearGradient>
					<linearGradient id={`${id}-groove`} x1="0" y1="0" x2="0" y2="1">
						<stop offset="0" stopColor="#5b6372" />
						<stop offset="0.5" stopColor="#0d1016" />
						<stop offset="1" stopColor="#6a7383" />
					</linearGradient>
					{/* Liquid fill base: pale icy blue. */}
					<linearGradient id={`${id}-fill`} x1="0" y1="0" x2="0" y2="1">
						<stop offset="0" stopColor="#c4d6ee" />
						<stop offset="0.55" stopColor="#7f9cc4" />
						<stop offset="1" stopColor="#a9c0df" />
					</linearGradient>
					{/* Thin oil-slick edge. */}
					<linearGradient id={`${id}-iris`} x1="0" y1="0" x2="1" y2="0.3">
						<stop offset="0" stopColor="#ff7ad9" />
						<stop offset="0.25" stopColor="#7ad7ff" />
						<stop offset="0.5" stopColor="#b6ff9c" />
						<stop offset="0.75" stopColor="#ffd27a" />
						<stop offset="1" stopColor="#a58bff" />
					</linearGradient>
					{/* Moving shine band. Position is frame-driven. */}
					<linearGradient
						id={`${id}-shine`}
						gradientUnits="userSpaceOnUse"
						x1={interpolate(frame, [0, 3 * fps], [cx - span * 1.6, cx + span * 1.6], {
							extrapolateLeft: 'clamp',
							extrapolateRight: 'clamp',
							easing: Easing.bezier(0.45, 0, 0.2, 1),
						})}
						x2={interpolate(frame, [0, 3 * fps], [cx - span * 1.6, cx + span * 1.6], {
							extrapolateLeft: 'clamp',
							extrapolateRight: 'clamp',
							easing: Easing.bezier(0.45, 0, 0.2, 1),
						}) + fontSize * 0.8}
						y1="0"
						y2={fontSize * 0.4}
					>
						<stop offset="0" stopColor="#fff" stopOpacity="0" />
						<stop offset="0.5" stopColor="#fff" stopOpacity="1" />
						<stop offset="1" stopColor="#fff" stopOpacity="0" />
					</linearGradient>
					<radialGradient id={`${id}-halo`}>
						<stop offset="0" stopColor="#fff" stopOpacity="0.9" />
						<stop offset="0.25" stopColor="#dfe9ff" stopOpacity="0.35" />
						<stop offset="1" stopColor="#dfe9ff" stopOpacity="0" />
					</radialGradient>

					<filter id={`${id}-glow`} x="-20%" y="-50%" width="140%" height="200%">
						<feGaussianBlur stdDeviation={fontSize * 0.06} />
					</filter>
					{/* Liquid gel: swirling noise highlights + a soft specular bevel. */}
					<filter id={`${id}-liquid`} x="-5%" y="-20%" width="110%" height="140%">
						<feTurbulence
							type="fractalNoise"
							baseFrequency={`${interpolate(frame, [0, 10 * fps], [0.004, 0.0055])} ${interpolate(frame, [0, 10 * fps], [0.012, 0.016])}`}
							numOctaves={2}
							seed={4}
							result="noise"
						/>
						{/* Noise red channel -> alpha, then keep only a narrow band: soft contour "ripples". */}
						<feColorMatrix
							in="noise"
							type="matrix"
							values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  1 0 0 0 0"
						/>
						<feComponentTransfer>
							<feFuncA type="table" tableValues="0 0 0 0.85 0.25 0 0.6 0 0" />
						</feComponentTransfer>
						<feGaussianBlur stdDeviation={fontSize * 0.012} result="swirlSoft" />
						<feComposite in="swirlSoft" in2="SourceAlpha" operator="in" result="swirl" />
						<feGaussianBlur in="SourceAlpha" stdDeviation={fontSize * 0.035} result="bump" />
						<feSpecularLighting
							in="bump"
							surfaceScale={fontSize * 0.02}
							specularConstant="1.1"
							specularExponent="28"
							lightingColor="#ffffff"
							result="spec"
						>
							<feDistantLight azimuth="235" elevation="38" />
						</feSpecularLighting>
						<feComposite in="spec" in2="SourceAlpha" operator="in" result="specIn" />
						{/* Inner shadow, so the gel looks recessed inside the chrome rim. */}
						<feFlood floodColor="#0b1220" />
						<feComposite in2="SourceAlpha" operator="out" />
						<feGaussianBlur stdDeviation={fontSize * 0.025} />
						<feComposite in2="SourceAlpha" operator="in" result="inner" />
						<feMerge>
							<feMergeNode in="SourceGraphic" />
							<feMergeNode in="inner" />
							<feMergeNode in="swirl" />
							<feMergeNode in="specIn" />
						</feMerge>
					</filter>
				</defs>

				{/* Layers are drawn from widest stroke to the fill.
				    A stroke is centered on the outline, so the fill covers its inner half. */}
				<use
					href={`#${id}-word`}
					fill="none"
					stroke="#ffffff"
					strokeWidth={fontSize * 0.16}
					filter={ref('glow')}
					opacity={0.45}
				/>
				<use href={`#${id}-word`} fill="none" stroke="#06080c" strokeWidth={fontSize * 0.13} />
				<use href={`#${id}-word`} fill="none" stroke={ref('chrome')} strokeWidth={fontSize * 0.11} />
				<use href={`#${id}-word`} fill="none" stroke={ref('groove')} strokeWidth={fontSize * 0.045} />
				<use href={`#${id}-word`} fill="none" stroke="#f4f8ff" strokeWidth={fontSize * 0.018} />
				<use href={`#${id}-word`} fill={ref('fill')} filter={ref('liquid')} />
				<use
					href={`#${id}-word`}
					fill="none"
					stroke={ref('iris')}
					strokeWidth={fontSize * 0.02}
					opacity={0.55}
					style={{mixBlendMode: 'screen'}}
				/>
				<use
					href={`#${id}-word`}
					fill="none"
					stroke={ref('shine')}
					strokeWidth={fontSize * 0.11}
					opacity={0.9}
					style={{mixBlendMode: 'screen'}}
				/>

				<Sparkle x={cx - span * 0.98} y={baseline - fontSize * 0.75} size={fontSize * 0.32} phase={0} haloId={`${id}-halo`} />
				<Sparkle x={cx + span * 0.98} y={baseline - fontSize * 0.75} size={fontSize * 0.36} phase={2} haloId={`${id}-halo`} />
				<Sparkle x={cx - span * 0.55} y={baseline - fontSize * 1.05} size={fontSize * 0.18} phase={4} haloId={`${id}-halo`} />
				<Sparkle x={cx + span * 0.9} y={baseline + fontSize * 0.2} size={fontSize * 0.26} phase={1} haloId={`${id}-halo`} />
			</svg>
		</AbsoluteFill>
	);
};
```

Register it like any other component (see [compositions.md](compositions.md)):

```tsx
<Composition
  id="ChromeTitle"
  component={ChromeText}
  width={1920}
  height={1080}
  fps={30}
  durationInFrames={150}
  defaultProps={{text: 'CHROME'}}
/>
```

## Rules

- SVG `id`s are global to the page. You MUST make them unique per instance (here with `useId()`), or two titles on screen will share and overwrite each other's gradients and filters.
- Animate only from `useCurrentFrame()`: the shine position with `interpolate()`, the sparkles with `Math.sin(frame / fps …)`. Do not use CSS animations or `Math.random()`.
- Keep `feTurbulence`'s `seed` constant. Changing it every frame makes the gel flicker. For a slow "flowing liquid" look, drift `baseFrequency` slightly over several seconds instead.
- Scale stroke widths, blur amounts and lighting from `fontSize`, so the look holds when the size changes.
- Leave room around the text: the glow and sparkles reach past the glyphs. Widen the filter region (`x`, `y`, `width`, `height` on `<filter>`) if the glow looks cut off.
- `<textPath>` rotates each glyph along the curve. If the design needs upright letters on an arch, place each letter in its own `<text>` and offset its `y` along the curve instead.

## Variations

- Gold: swap the chrome bands for `#fff6d5 → #c8962e → #4a3208 → #ffe9a8`, and the gel fill for amber.
- No gel: drop the fill layer and give the rim a darker fill, for a hollow chrome outline.
- Reveal: animate `opacity` and `scale` of the whole `<svg>` inline with `interpolate()`, and start the shine sweep once the reveal ends.
- Canvas post-processing: to add `glow()`, `starburst()` or `chromaticAberration()` from `@remotion/effects`, wrap the title in `<HtmlInCanvas>`. See [effects.md](effects.md).
