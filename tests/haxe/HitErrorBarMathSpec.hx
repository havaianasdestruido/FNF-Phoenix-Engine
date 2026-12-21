import backend.HitErrorBarMath;

/** Verifies hit error bar scale mapping and bounded history selection. */
class HitErrorBarMathSpec
{
  /** Run all pure hit error bar math checks. */
  static function main():Void
  {
    close(HitErrorBarMath.markerX(0, 100, 0), 118, 'zero is centered');
    close(HitErrorBarMath.markerX(100, 100, 0), 0, 'positive early is left');
    close(HitErrorBarMath.markerX(-100, 100, 0), 236, 'negative late is right');
    close(HitErrorBarMath.markerX(200, 100, 0), 0, 'positive clamps');
    close(HitErrorBarMath.markerX(-200, 100, 0), 236, 'negative clamps');
    close(HitErrorBarMath.markerX(20, 0, 10), 10, 'non-positive window is safe');
    check(HitErrorBarMath.label(12.4) == 'Early 12 ms', 'positive label');
    check(HitErrorBarMath.label(-9.6) == 'Late 10 ms', 'negative label');
    check(HitErrorBarMath.label(0) == 'Perfect 0 ms', 'zero label');
    check(HitErrorBarMath.firstVisibleIndex(0) == 0, 'empty history');
    check(HitErrorBarMath.firstVisibleIndex(10) == 0, 'short history starts at zero');
    check(HitErrorBarMath.firstVisibleIndex(15) == 0, 'capacity history starts at zero');
    check(HitErrorBarMath.firstVisibleIndex(21) == 6, 'long history keeps last capacity');
    Sys.println('HitErrorBarMathSpec: PASS');
  }

  /**
   * Assert a floating-point result within tolerance.
   * @param actual Computed value.
   * @param expected Expected value.
   * @param label Test description.
   * @throws On a failed assertion.
   */
  static function close(actual:Float, expected:Float, label:String):Void
  {
    if (Math.isNaN(actual) || Math.abs(actual - expected) > 0.0001)
      throw 'FAIL: $label expected $expected, got $actual';
  }

  /**
   * Assert a condition.
   * @param condition Condition under test.
   * @param label Test description.
   * @throws On a failed assertion.
   */
  static function check(condition:Bool, label:String):Void
  {
    if (!condition) throw 'FAIL: $label';
  }
}
