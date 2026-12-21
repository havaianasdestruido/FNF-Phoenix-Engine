import backend.CountdownStyle;

/** Verifies countdown lengths and the fallback for unknown saved styles. */
class CountdownStyleSpec
{
  /** Run countdown style regression cases. */
  static function main():Void
  {
    check(CountdownStyle.NORMAL, 0);
    check(CountdownStyle.SHORT, 2);
    check(CountdownStyle.OFF, 5);
    check(null, 0);
    check('Unknown', 0);
    Sys.println('CountdownStyleSpec: PASS');
  }

  /**
   * Verify the first callback index.
   * @param style Saved style.
   * @param expected Expected index.
   * @throws On a failed assertion.
   */
  static function check(style:String, expected:Int):Void
  {
    final actual = CountdownStyle.firstTick(style);
    if (actual != expected) throw 'FAIL: $style expected $expected, got $actual';
  }
}
