# Colour maths for theme scripts (jq module; use: jq -L theme/lib 'include "color"; ...').
# sRGB hex <-> OKLab/OKLCH (Bjorn Ottosson's matrices), WCAG 2 contrast.
# Hue in degrees 0..360. No cbrt in jq 1.8: cbrt is sign * |x|^(1/3).

def cbrt: if . < 0 then -((-.) | pow(.; 1/3)) else pow(.; 1/3) end;

def hexval: ascii_downcase | explode
  | map(if . >= 97 then . - 87 else . - 48 end) | .[0] * 16 + .[1];

# "#RRGGBB" -> [r,g,b] in 0..1 (gamma-encoded)
def hex2rgb:
  if type == "string" and test("^#[0-9A-Fa-f]{6}$") then
    [.[1:3], .[3:5], .[5:7]] | map((. | hexval) / 255)
  else error("not a #RRGGBB colour: \(.)") end;

def to_linear: if . <= 0.04045 then . / 12.92 else pow((. + 0.055) / 1.055; 2.4) end;
def to_gamma:  if . <= 0.0031308 then . * 12.92 else 1.055 * pow(.; 1 / 2.4) - 0.055 end;

# [r,g,b] gamma 0..1 -> [L,a,b]
def rgb2oklab:
  map(to_linear) as [$r, $g, $b]
  | ((0.4122214708 * $r + 0.5363325363 * $g + 0.0514459929 * $b) | cbrt) as $l
  | ((0.2119034982 * $r + 0.6806995451 * $g + 0.1073969566 * $b) | cbrt) as $m
  | ((0.0883024619 * $r + 0.2817188376 * $g + 0.6299787005 * $b) | cbrt) as $s
  | [0.2104542553 * $l + 0.7936177850 * $m - 0.0040720468 * $s,
     1.9779984951 * $l - 2.4285922050 * $m + 0.4505937099 * $s,
     0.0259040371 * $l + 0.7827717662 * $m - 0.8086757660 * $s];

# [L,a,b] -> [r,g,b] LINEAR, may be out of 0..1
def oklab2linear:
  . as [$L, $a, $b]
  | (($L + 0.3963377774 * $a + 0.2158037573 * $b) | pow(.; 3)) as $l
  | (($L - 0.1055613458 * $a - 0.0638541728 * $b) | pow(.; 3)) as $m
  | (($L - 0.0894841775 * $a - 1.2914855480 * $b) | pow(.; 3)) as $s
  | [ 4.0767416621 * $l - 3.3077115913 * $m + 0.2309699292 * $s,
     -1.2684380046 * $l + 2.6097574011 * $m - 0.3413193965 * $s,
     -0.0041960863 * $l - 0.7034186147 * $m + 1.7076998810 * $s];

def pi: 3.141592653589793;

# [L,a,b] <-> [L,C,H]
def oklab2lch: . as [$L, $a, $b]
  | [$L, (($a * $a + $b * $b) | sqrt),
     ((atan2($b; $a) * 180 / pi) | if . < 0 then . + 360 else . end)];
def lch2oklab: . as [$L, $C, $H]
  | ($H * pi / 180) as $h | [$L, $C * ($h | cos), $C * ($h | sin)];

def hex2lch: hex2rgb | rgb2oklab | oklab2lch;

def in_gamut: all(.[]; . >= -0.0005 and . <= 1.0005);

# [L,C,H] -> same L and H, the largest C <= given C that fits in sRGB (bisection)
def gamut_clip:
  . as [$L, $C, $H]
  | if ([$L, $C, $H] | lch2oklab | oklab2linear | in_gamut) then .
    else [0, $C]
      | reduce range(24) as $_ (.;
          ((.[0] + .[1]) / 2) as $mid
          | if ([$L, $mid, $H] | lch2oklab | oklab2linear | in_gamut)
            then [$mid, .[1]] else [.[0], $mid] end)
      | [$L, .[0], $H]
    end;

def byte2hex: "0123456789ABCDEF" as $h | $h[(. / 16 | floor):(. / 16 | floor) + 1] + $h[(. % 16):(. % 16) + 1];

# [L,C,H] -> "#RRGGBB" (gamut-clipped)
def lch2hex:
  gamut_clip | lch2oklab | oklab2linear
  | map(if . < 0 then 0 elif . > 1 then 1 else . end | to_gamma | . * 255 | round
        | if . < 0 then 0 elif . > 255 then 255 else . end | byte2hex)
  | "#" + join("");

# WCAG 2 relative luminance and contrast of two hex colours
def luminance: hex2rgb | map(to_linear) | 0.2126 * .[0] + 0.7152 * .[1] + 0.0722 * .[2];
def contrast($a; $b):
  ([($a | luminance), ($b | luminance)] | sort) as [$lo, $hi]
  | ($hi + 0.05) / ($lo + 0.05);

# $fg over $bg at opacity $o (gamma-space blend, as compositors do) -> hex
def blend($fg; $bg; $o):
  [($fg | hex2rgb), ($bg | hex2rgb)] | transpose
  | map(.[0] * $o + .[1] * (1 - $o)) | map(. * 255 | round | byte2hex) | "#" + join("");

# Dominant accent hue of an image sample. Input: array of "#RRGGBB" pixels.
# Pixels with chroma >= 0.02 and lightness 0.15..0.95 vote for 10-degree hue
# bins, weighted by chroma; bins are smoothed [1,2,1] around the circle and the
# peak's chroma-weighted mean hue (peak bin +-1) is returned.
# Output: {hue, share} (share = fraction of pixels that voted), or {hue: null}
# when the image is too grey (share < 0.02).
def dominant_hue:
  length as $n
  | [ .[] | hex2lch | select(.[1] >= 0.02 and .[0] >= 0.15 and .[0] <= 0.95) ] as $px
  | (if $n == 0 then 0 else ($px | length) / $n end) as $share
  | if $share < 0.02 then {hue: null, share: $share} else
      (reduce $px[] as $p ([range(36) | 0]; .[($p[2] / 10 | floor) % 36] += $p[1])) as $bins
      | [range(36) as $i | $bins[($i + 35) % 36] + 2 * $bins[$i] + $bins[($i + 1) % 36]] as $sm
      | ($sm | indices(max) | .[0]) as $peak
      | [$px[] | select(
          (((.[2] / 10 | floor) - $peak + 36) % 36) as $d | $d <= 1 or $d == 35)] as $sel
      | ([$sel[] | .[1] * (.[2] * pi / 180 | cos)] | add) as $x
      | ([$sel[] | .[1] * (.[2] * pi / 180 | sin)] | add) as $y
      | {hue: (atan2($y; $x) * 180 / pi | if . < 0 then . + 360 else . end | . * 10 | round / 10),
         share: ($share * 1000 | round / 1000)}
    end;
