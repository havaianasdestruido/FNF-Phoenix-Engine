import backend.SustainOpacity;

/** Verifies sustain opacity bounds and note type isolation. */
class SustainOpacitySpec
{
  /** Runs all multiplier cases. */
  static function main():Void
  {
    check(false, false, 0, 1);
    check(false, true, 0, 1);
    check(true, true, 0, 1);
    check(true, false, 1, 1);
    check(true, false, 0.35, 0.35);
    check(true, false, 0, 0);
    check(true, false, -1, 0);
    check(true, false, 2, 1);
    check(true, false, Math.NaN, 1);
  }

  /** Checks a segment multiplier.
   * @param sustain Whether the segment is a sustain.
   * @param end Whether the segment is an end cap.
   * @param opacity Requested opacity.
   * @param expected Required multiplier.
   */
  static function check(sustain:Bool, end:Bool, opacity:Float, expected:Float):Void
  {
    final actual:Float = SustainOpacity.multiplier(sustain, end, opacity);
    if (actual != expected) throw 'Expected $expected, got $actual';
  }
}
