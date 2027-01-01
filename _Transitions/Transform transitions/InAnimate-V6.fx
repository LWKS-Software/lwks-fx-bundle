// @Maintainer Danas
// @Released 2026-12-29
// @Author Danas
// @Created 2026-09-17

/**
 InAnimate V6 is a procedural entry and exit animation engine for Lightworks.  It drives
 multi-axis directional whips, custom on-screen start and exit points, zoom transitions,
 linked angular spins, opacity fades, and stratified Gaussian shutter motion blur
 automatically from Lightworks' _Progress parameter, eliminating manual timeline
 keyframing for graphics, lower thirds, logos, and video clips.

   [*] Target Layout
      [*] Position:  On-screen draggable resting position (X/Y) for the animated layer.
      [*] Scale:  Resting scale of the foreground layer.
      [*] Base angle:  Static resting rotation angle in degrees.
      [*] Composite over Bg:  Composites the animated foreground over the Bg input using
          alpha-accurate Porter-Duff blending.  Switch off to output straight alpha only.
   [*] Timing & Motion
      [*] In duration:  Fraction of clip duration dedicated to the entry phase (0% = off).
      [*] Out duration:  Fraction of clip duration dedicated to the exit phase (0% = off).
      [*] Whip reach:  Off-screen travel distance for directional entry and exit whips.
   [*] Motion Blur
      [*] Enable motion blur:  Master switch to enable or disable temporal motion blur.
      [*] Blur:  Shutter-angle intensity when motion blur is enabled (uses
          24-tap stratified Gaussian temporal sampling to eliminate onion-skin ghosting).
   [*] Curve Adjustment
      [*] Curve power:  Exponent sharpness for Custom Parametric easing.
      [*] Overshoot:  Spring overshoot intensity for Back and Custom easing.
   [*] In Action
      [*] Easing preset:  The action can be a smooth S-curve, an elastic bounce, can run
          out exponentially, overshoot, be linear or set to a custom parametric mode.
      [*] Whip direction:  Can be disabled, move from a custom start point, from the
          left, the right, top or bottom, the top left, top right, bottom left or bottom
          right.
      [*] Start point:  On-screen draggable starting position (X/Y) used when Whip
          direction is set to From Custom Point.  Supports both on-screen and off-screen
          coordinates (-100% to 200%).
      [*] Zoom action:  Can be none, zoom in or zoom out.
      [*] Fade:  Enables or disables effect fading.
   [*] In Spin
      [*] Enable spin:  Self explanatory.
      [*] Spin mode:  Selects between continuous spinning and damped oscillation.
      [*] Start angle:  Self explanatory.
      [*] End angle:  Self explanatory.
      [*] Spin cycles:  The number of spin cycles that will be executed before the
          transition ends.
   [*] Out Action
      [*] Easing preset:  As for In Action mode.
      [*] Symmetric exit easing:  Automatically mirrors the Out easing curve so
          elements accelerate smoothly out of rest (with anticipation on Back/Elastic).
      [*] Whip direction:  As for In Action mode, moving toward a custom exit point, or
          toward the selected edge or corner.
      [*] Exit point:  On-screen draggable exit destination (X/Y) used when Whip
          direction is set to To Custom Point.  Supports both on-screen and off-screen
          coordinates (-100% to 200%).
      [*] Zoom action:  As for In Action mode.
      [*] Fade:  As for In Action mode.
   [*] Out Spin
      [*] Enable spin:  Self explanatory.
      [*] Spin mode:  As for In Spin mode.
      [*] Link start to end:  Self explanatory.
      [*] Start angle:  Self explanatory.
      [*] End angle:  Self explanatory.
      [*] Spin cycles:  As for In Spin mode.

 NOTE:  This effect is only suitable for use with Lightworks version 2023 and higher.
*/

//-----------------------------------------------------------------------------------------//
// Lightworks user effect InAnimate-V6.fx
//
// Version history:
//
// Updated 2026-12-29 (V6.0):
// - Added From Custom Point (Start point X/Y) in In Action and To Custom Point (Exit
//   point X/Y) in Out Action for full 3-point procedural motion paths (Start -> Position
//   -> Exit) with draggable on-screen crosshairs, full easing/overshoot support, and
//   automatic shutter motion blur, while keeping off-screen directional whips as default.
// - Adopted jwrl's concise group/parameter UI naming and 1-to-1 docstring layout from
//   InAnimate-V5-jwrl.fx.
// - Dropped redundant #include "_utils.fx" per jwrl's 2026 Lightworks guidance
//   (IsOutOfBounds, ReadPixel, DeclareInput/DeclareInputs, and DeclareMask are built in).
//
// Updated 2026-12-13 (V5.1a):
// - Changed category from "DVE" / "Transform plus" to "Mix" / "Transform transitions"
//   per jwrl's recommendation for consistency with Community Effects transitions.
//
// Revised 2026-12-12 (V5.1):
// - Added dedicated Motion Blur enable toggle and intensity slider.
// - Upgraded motion blur from 11 uniform taps to 24 Gaussian-weighted stratified taps
//   with Interleaved Gradient Noise sub-bin jitter and duration-proportional shutter
//   span (eliminates discrete onion-skin ghosting for silky photographic streaks).
// - Fixed inverted entry whip direction signs so From Left / From Right / From Top /
//   From Bottom and all 4 diagonals enter from the exact stated screen side/corner.
// - Refined Elastic Bounce curve so entry motion is clearly visible before settling with
//   a natural damped spring overshoot.
// - Added independent In easing preset and Out easing preset selectors.
//
// Revised 2026-12-12 (V5.0):
// - Full Lightworks 2023+/2026 User Effects compliance (CanSize, Windows ps_3_0 guard,
//   DeclarePass input normalization, full RGBA DeclareMask, SpecifiesPointX/Y crosshair,
//   DisplayAsPercentage, SpecifiesAngle, premultiplied alpha accumulation, 1px edge
//   anti-aliasing, continuous/damped spin).
//
// Previous: InAnimate-V5-jwrl.fx / InAnimate-V5.fx (2026-12-13).
//-----------------------------------------------------------------------------------------//

DeclareLightworksEffect ("InAnimate V6", "Mix", "Transform transitions", "Procedural entry/exit motion engine with custom start/exit points, separate In/Out easing, spin, zoom, and silky shutter motion blur", "CanSize");

//-----------------------------------------------------------------------------------------//
// Inputs
//-----------------------------------------------------------------------------------------//

DeclareInputs (Fg, Bg);

DeclareMask;

//-----------------------------------------------------------------------------------------//
// Parameters
//-----------------------------------------------------------------------------------------//

// Target Layout
DeclareFloatParam (PosX,          "Position",          "Target Layout", "SpecifiesPointX|DisplayAsPercentage", 0.5, -0.5, 1.5);
DeclareFloatParam (PosY,          "Position",          "Target Layout", "SpecifiesPointY|DisplayAsPercentage", 0.5, -0.5, 1.5);
DeclareFloatParam (TargetScale,   "Scale",             "Target Layout", "DisplayAsPercentage",                 1.0,  0.05, 5.0);
DeclareFloatParam (TargetAngle,   "Base angle",        "Target Layout", "SpecifiesAngle",                      0.0, -360.0, 360.0);
DeclareBoolParam  (CompositeBg,   "Composite over Bg", "Target Layout", true);

// Timing & Motion
DeclareFloatParam (InTime,        "In duration",  "Timing & Motion", "DisplayAsPercentage", 0.25, 0.0, 0.50);
DeclareFloatParam (OutTime,       "Out duration", "Timing & Motion", "DisplayAsPercentage", 0.25, 0.0, 0.50);
DeclareFloatParam (WhipReach,     "Whip reach",   "Timing & Motion", "DisplayAsPercentage", 1.50, 0.25, 3.0);

// Motion Blur
DeclareBoolParam  (MotionBlurEnable, "Enable motion blur", "Motion Blur", true);
DeclareFloatParam (BlurStrength,     "Blur",               "Motion Blur", "DisplayAsPercentage", 0.40, 0.0, 1.0);

// Curve Adjustment
DeclareFloatParam (CurvePower,      "Curve power", "Curve Adjustment", kNoFlags,              2.0, 0.2, 5.0);
DeclareFloatParam (OvershootAmount, "Overshoot",   "Curve Adjustment", "DisplayAsPercentage", 0.0, 0.0, 1.0);

// In Action
DeclareIntParam   (InEasingStyle, "Easing preset",  "In Action", 0, "Smooth S-Curve|Elastic Bounce|Exponential Out|Back / Overshoot|Linear|Custom Parametric");
DeclareIntParam   (InWhip,        "Whip direction", "In Action", 2, "None|From Custom Point|From Left|From Right|From Top|From Bottom|From Top-Left|From Top-Right|From Bottom-Left|From Bottom-Right");
DeclareFloatParam (InStartX,      "Start point",    "In Action", "SpecifiesPointX|DisplayAsPercentage", 0.15, -1.0, 2.0);
DeclareFloatParam (InStartY,      "Start point",    "In Action", "SpecifiesPointY|DisplayAsPercentage", 0.50, -1.0, 2.0);
DeclareIntParam   (InZoom,        "Zoom action",    "In Action", 1, "None|Zoom In (Grow)|Zoom Out (Shrink)");
DeclareBoolParam  (InFade,        "Fade",           "In Action", true);

// In Spin
DeclareBoolParam  (InSpinEnable, "Enable spin", "In Spin", false);
DeclareIntParam   (InSpinMode,   "Spin mode",   "In Spin", 0, "Continuous|Damped Oscillation");
DeclareFloatParam (InStartAngle, "Start angle", "In Spin", "SpecifiesAngle", -360.0, -720.0, 720.0);
DeclareFloatParam (InEndAngle,   "End angle",   "In Spin", "SpecifiesAngle",    0.0, -720.0, 720.0);
DeclareFloatParam (InSpinCycles, "Spin cycles", "In Spin", kNoFlags,            1.0,    0.5,  10.0);

// Out Action
DeclareIntParam   (OutEasingStyle, "Easing preset",         "Out Action", 0, "Smooth S-Curve|Elastic Bounce|Exponential Out|Back / Overshoot|Linear|Custom Parametric");
DeclareBoolParam  (SymmetricExit,  "Symmetric exit easing", "Out Action", true);
DeclareIntParam   (OutWhip,        "Whip direction",        "Out Action", 0, "None|To Custom Point|To Left|To Right|To Top|To Bottom|To Top-Left|To Top-Right|To Bottom-Left|To Bottom-Right");
DeclareFloatParam (OutEndX,        "Exit point",            "Out Action", "SpecifiesPointX|DisplayAsPercentage", 0.85, -1.0, 2.0);
DeclareFloatParam (OutEndY,        "Exit point",            "Out Action", "SpecifiesPointY|DisplayAsPercentage", 0.50, -1.0, 2.0);
DeclareIntParam   (OutZoom,        "Zoom action",           "Out Action", 0, "None|Zoom Out (Shrink)|Zoom In (Grow)");
DeclareBoolParam  (OutFade,        "Fade",                  "Out Action", false);

// Out Spin
DeclareBoolParam  (OutSpinEnable, "Enable spin",       "Out Spin", false);
DeclareIntParam   (OutSpinMode,   "Spin mode",         "Out Spin", 0, "Continuous|Damped Oscillation");
DeclareBoolParam  (LinkOutToIn,   "Link start to end", "Out Spin", true);
DeclareFloatParam (OutStartAngle, "Start angle",       "Out Spin", "SpecifiesAngle",   0.0, -720.0, 720.0);
DeclareFloatParam (OutEndAngle,   "End angle",         "Out Spin", "SpecifiesAngle", 360.0, -720.0, 720.0);
DeclareFloatParam (OutSpinCycles, "Spin cycles",       "Out Spin", kNoFlags,           1.0,    0.5,  10.0);

// System parameters
DeclareFloatParam (_Progress);
DeclareFloatParam (_OutputAspectRatio);
DeclareFloatParam (_OutputWidth);
DeclareFloatParam (_OutputHeight);

//-----------------------------------------------------------------------------------------//
// Definitions and declarations
//-----------------------------------------------------------------------------------------//

#ifdef WINDOWS
#define PROFILE ps_3_0
#endif

#define PI          3.14159265
#define TWO_PI      6.28318530
#define DEG_TO_RAD  0.01745329
#define DIAG_SCALE  0.70710678
#define BLUR_TAPS   24

float4 _TransparentBlack = float4 (0.0, 0.0, 0.0, 0.0);

//-----------------------------------------------------------------------------------------//
// Functions
//-----------------------------------------------------------------------------------------//

// Interleaved Gradient Noise (blue-noise-like spatial distribution for smooth blur stratification)
float IgnNoise (float2 p)
{
   return frac (52.9829189 * frac (dot (p, float2 (0.06711056, 0.00583715))));
}

float EaseCustom (float x, float power, float overshoot)
{
   x = saturate (x);
   float pwr = max (0.2, power);
   float baseEase = 1.0 - pow (max (0.00001, 1.0 - x), pwr);
   if (x >= 0.9999) baseEase = 1.0;
   float bounceWave = sin (x * PI * 1.5) * exp (-x * 4.0) * overshoot;
   return baseEase + bounceWave;
}

float EvaluateEase (float x, int style, float power, float overshoot)
{
   x = saturate (x);

   if (style == 0)
   {
      // Smooth S-Curve
      return x * x * (3.0 - 2.0 * x);
   }
   else if (style == 1)
   {
      // Broadcast Elastic Bounce: enters cleanly from chosen direction, crisp ~23% overshoot, settles to exact 1.0
      if (x <= 0.0001 || x >= 0.9999) return x;
      float raw = 1.0 - exp (-6.5 * x) * cos (x * TWO_PI / 0.48);
      return lerp (raw, 1.0, smoothstep (0.85, 1.0, x));
   }
   else if (style == 2)
   {
      // Exponential Out
      return (x >= 0.9999) ? 1.0 : (1.0 - pow (2.0, -10.0 * x));
   }
   else if (style == 3)
   {
      // Back / Overshoot
      float s = 1.70158 + clamp (overshoot, 0.0, 2.0) * 2.5;
      float xm = x - 1.0;
      return (xm * xm * ((s + 1.0) * xm + s) + 1.0);
   }
   else if (style == 4)
   {
      // Linear
      return x;
   }

   return EaseCustom (x, power, overshoot);
}

// Entry Whip: returns canvas-space displacement so the element visibly starts on the stated
// edge/corner (or custom start point) and settles to resting targetCenter (offset = 0).
float2 GetInWhipVector (int mode, float easeFactor, float reach, float2 customStartOffset)
{
   if (mode == 1) return customStartOffset * (1.0 - easeFactor);  // From Custom Point

   float dist = reach * (1.0 - easeFactor);
   float diag = dist * DIAG_SCALE;

   if (mode == 2) return float2 (-dist,  0.0);   // From Left
   if (mode == 3) return float2 ( dist,  0.0);   // From Right
   if (mode == 4) return float2 ( 0.0, -dist);   // From Top
   if (mode == 5) return float2 ( 0.0,  dist);   // From Bottom
   if (mode == 6) return float2 (-diag, -diag);  // From Top-Left
   if (mode == 7) return float2 ( diag, -diag);  // From Top-Right
   if (mode == 8) return float2 (-diag,  diag);  // From Bottom-Left
   if (mode == 9) return float2 ( diag,  diag);  // From Bottom-Right

   return float2 (0.0, 0.0);
}

// Exit Whip: moves element from resting targetCenter toward the stated edge/corner
// (or custom exit point).
float2 GetOutWhipVector (int mode, float easeFactor, float reach, float2 customEndOffset)
{
   if (mode == 1) return customEndOffset * easeFactor;            // To Custom Point

   float dist = reach * easeFactor;
   float diag = dist * DIAG_SCALE;

   if (mode == 2) return float2 (-dist,  0.0);   // To Left
   if (mode == 3) return float2 ( dist,  0.0);   // To Right
   if (mode == 4) return float2 ( 0.0, -dist);   // To Top
   if (mode == 5) return float2 ( 0.0,  dist);   // To Bottom
   if (mode == 6) return float2 (-diag, -diag);  // To Top-Left
   if (mode == 7) return float2 ( diag, -diag);  // To Top-Right
   if (mode == 8) return float2 (-diag,  diag);  // To Bottom-Left
   if (mode == 9) return float2 ( diag,  diag);  // To Bottom-Right

   return float2 (0.0, 0.0);
}

// Continuous or damped-oscillation spin angle (strictly continuous at 0 and 1, no snap)
float ComputeSpinAngle (float easeVal, float rawProgress, int spinMode, float startDeg, float endDeg, float cycles)
{
   float cyc = max (0.5, cycles);
   float delta = endDeg - startDeg;

   if (spinMode == 1)
   {
      float p = saturate (rawProgress);
      float damp = (1.0 - p) * (1.0 - p);
      return endDeg - delta * damp * cos (p * cyc * TWO_PI);
   }

   float extraTurns = max (0.0, cyc - 1.0) * 360.0;
   float dirSign = (delta < 0.0) ? -1.0 : 1.0;
   float totalDelta = delta + extraTurns * dirSign;

   return startDeg + totalDelta * easeVal;
}

// Evaluates transformed foreground at a given timeline progress tSample.
// Returns premultiplied RGBA so multi-tap motion blur accumulates cleanly without dark halos.
float4 SampleFgAtTime (sampler srcSampler, float2 canvasUV, float tSample, float aspect, float2 invRes, float inDur, float outDur)
{
   float t = saturate (tSample);
   float outStart = 1.0 - outDur;
   float reach = clamp (WhipReach, 0.1, 4.0) * max (1.0, clamp (TargetScale, 0.05, 5.0));

   // 1. Entry & Exit phase progress with independent In / Out easing presets
   float inProg  = (inDur  > 0.0001) ? saturate (t / inDur) : 1.0;
   float outProg = (outDur > 0.0001) ? saturate ((t - outStart) / outDur) : 0.0;

   float easeIn  = (inDur > 0.0001)
                   ? EvaluateEase (inProg, InEasingStyle, CurvePower, OvershootAmount)
                   : 1.0;
   float easeOut = 0.0;
   if (outDur > 0.0001 && outProg > 0.0)
   {
      easeOut = SymmetricExit
                ? (1.0 - EvaluateEase (1.0 - outProg, OutEasingStyle, CurvePower, OvershootAmount))
                : EvaluateEase (outProg, OutEasingStyle, CurvePower, OvershootAmount);
   }

   bool inExitPhase = (outDur > 0.0001) && (t >= outStart);

   // 2. Resting target and custom start/exit offsets (SpecifiesPointY: 0=bottom, 1=top -> UV: 0=top, 1=bottom)
   float2 targetCenter  = float2 (PosX,     1.0 - PosY);
   float2 inStartOffset = float2 (InStartX, 1.0 - InStartY) - targetCenter;
   float2 outEndOffset  = float2 (OutEndX,  1.0 - OutEndY)  - targetCenter;

   // Directional Whip or Custom Point displacement
   float2 currentOffset = inExitPhase
                          ? GetOutWhipVector (OutWhip, easeOut, reach, outEndOffset)
                          : GetInWhipVector (InWhip, easeIn, reach, inStartOffset);

   // 3. Scale (Zoom)
   float phaseScale = 1.0;
   if (!inExitPhase)
   {
      if (InZoom == 1)      phaseScale = lerp (0.0, 1.0, easeIn);
      else if (InZoom == 2) phaseScale = lerp (3.0, 1.0, easeIn);
   }
   else
   {
      if (OutZoom == 1)      phaseScale = lerp (1.0, 0.0, easeOut);
      else if (OutZoom == 2) phaseScale = lerp (1.0, 3.0, easeOut);
   }

   float zoomFade = smoothstep (0.002, 0.015, phaseScale);
   if (zoomFade <= 0.0001)
      return _TransparentBlack;

   float activeScale = max (0.002, clamp (TargetScale, 0.05, 5.0) * max (0.002, phaseScale));

   // 4. Linked Angular Spin (continuous across In -> Hold -> Out)
   float restingAngle = InSpinEnable ? InEndAngle : (OutSpinEnable ? OutStartAngle : 0.0);
   float effectiveOutStart = (LinkOutToIn && InSpinEnable) ? InEndAngle : OutStartAngle;
   float spinOffset = restingAngle;

   if (inDur > 0.0001 && t < inDur)
   {
      spinOffset = InSpinEnable
                   ? ComputeSpinAngle (easeIn, inProg, InSpinMode, InStartAngle, InEndAngle, InSpinCycles)
                   : restingAngle;
   }
   else if (inExitPhase)
   {
      spinOffset = OutSpinEnable
                   ? ComputeSpinAngle (easeOut, outProg, OutSpinMode, effectiveOutStart, OutEndAngle, OutSpinCycles)
                   : restingAngle;
   }

   float totalAngle = (TargetAngle + spinOffset) * DEG_TO_RAD;

   // 5. Opacity (Fade)
   float activeAlpha = 1.0;
   if (!inExitPhase)
   {
      if (InFade) activeAlpha = saturate (easeIn);
   }
   else
   {
      if (OutFade) activeAlpha = saturate (1.0 - easeOut);
   }
   activeAlpha *= zoomFade;

   if (activeAlpha <= 0.0001)
      return _TransparentBlack;

   // 6. Aspect-corrected inverse coordinate transform
   float2 uv = canvasUV - targetCenter - currentOffset;

   uv.x *= aspect;

   float sinA, cosA;
   sincos (totalAngle, sinA, cosA);
   uv = float2 (uv.x * cosA - uv.y * sinA, uv.x * sinA + uv.y * cosA);

   uv /= activeScale;
   uv.x /= aspect;
   uv += float2 (0.5, 0.5);

   // 7. 1-pixel anti-aliased edge feathering on transformed frame bounds
   float2 edgeFeather = max (float2 (0.0005, 0.0005), invRes / activeScale);
   float2 distToEdge  = float2 (0.5, 0.5) - abs (uv - float2 (0.5, 0.5));
   float2 edgeMask    = saturate ((distToEdge + edgeFeather * 0.5) / edgeFeather);
   float  aaEdge      = min (edgeMask.x, edgeMask.y);

   if (aaEdge <= 0.0001)
      return _TransparentBlack;

   float4 fgSample = ReadPixel (srcSampler, uv);
   float finalA = saturate (fgSample.a * activeAlpha * aaEdge);

   return float4 (fgSample.rgb * finalA, finalA);
}

//-----------------------------------------------------------------------------------------//
// Code
//-----------------------------------------------------------------------------------------//

// Normalize both inputs to sequence canvas geometry (preserves CanSize resolution independence)
DeclarePass (Fgd)
{
   return ReadPixel (Fg, uv1);
}

DeclarePass (Bgd)
{
   return ReadPixel (Bg, uv2);
}

DeclareEntryPoint (InAnimate)
{
   float aspect = max (0.25, _OutputAspectRatio);
   float2 outRes = float2 (max (1.0, _OutputWidth), max (1.0, _OutputHeight));
   float2 invRes = float2 (1.0 / outRes.x, 1.0 / outRes.y);

   // Safely normalize In/Out durations if user types overlapping values summing > 100%
   float inDur  = clamp (InTime,  0.0, 1.0);
   float outDur = clamp (OutTime, 0.0, 1.0);
   float sumDur = inDur + outDur;
   if (sumDur > 1.0)
   {
      inDur  /= sumDur;
      outDur /= sumDur;
   }

   float t = saturate (_Progress);
   float blurAmt = MotionBlurEnable ? clamp (BlurStrength, 0.0, 1.0) : 0.0;

   // Duration-proportional photographic shutter window (prevents excessive multi-copy ghosting)
   float activeDur = (t < (inDur + 0.02)) ? max (0.04, inDur) : max (0.04, outDur);
   float shutterSpan = blurAmt * min (0.024, activeDur * 0.11);
   float halfShutter = shutterSpan * 0.5;

   // Fast 1-sample early-exit when blur is disabled, zero, or during static Hold
   bool inHold = (t > (inDur + halfShutter)) && (t < ((1.0 - outDur) - halfShutter));
   bool hasInMotion  = (InWhip != 0)  || (InZoom != 0)  || InSpinEnable;
   bool hasOutMotion = (OutWhip != 0) || (OutZoom != 0) || OutSpinEnable;
   bool needsBlur = MotionBlurEnable && (blurAmt > 0.001) && !inHold && (hasInMotion || hasOutMotion);

   float4 accPremul = _TransparentBlack;

   if (!needsBlur)
   {
      accPremul = SampleFgAtTime (Fgd, uv3, t, aspect, invRes, inDur, outDur);
   }
   else
   {
      // 24-tap stratified Gaussian temporal sampling with IGN sub-bin jitter
      float2 pxCoord = uv3 * outRes;
      float jitter = IgnNoise (pxCoord + float2 (t * 97.3, t * 53.1));
      float binW = 2.0 / float (BLUR_TAPS);
      float weightSum = 0.0;

      for (int i = 0; i < BLUR_TAPS; i++)
      {
         float u = -1.0 + (float (i) + jitter) * binW;    // Stratified in [-1 .. +1]
         float w = exp (-2.6 * u * u);                    // Smooth Gaussian shutter envelope
         float tTap = clamp (t + u * halfShutter, 0.0, 1.0);

         accPremul += SampleFgAtTime (Fgd, uv3, tTap, aspect, invRes, inDur, outDur) * w;
         weightSum += w;
      }

      accPremul /= max (0.0001, weightSum);
   }

   // Unpremultiply cleanly to straight RGBA (prevents dark fringing on edges/fades)
   float fgA = saturate (accPremul.a);
   float3 fgRGB = (fgA > 0.0001) ? saturate (accPremul.rgb / fgA) : float3 (0.0, 0.0, 0.0);

   float4 bg = tex2D (Bgd, uv3);
   float4 retval;

   if (CompositeBg)
   {
      float outA = fgA + bg.a * (1.0 - fgA);
      float3 outRGB = (outA > 0.0001)
                      ? ((fgRGB * fgA + bg.rgb * bg.a * (1.0 - fgA)) / outA)
                      : float3 (0.0, 0.0, 0.0);
      retval = float4 (outRGB, outA);
   }
   else
   {
      retval = float4 (fgRGB, fgA);
   }

   // Apply Lightworks built-in mask using full RGBA mask channels
   float4 maskBase = CompositeBg ? bg : _TransparentBlack;
   return lerp (maskBase, retval, tex2D (Mask, uv3));
}
