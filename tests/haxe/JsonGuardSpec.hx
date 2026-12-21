import backend.JsonGuard;

/** Ensures malformed user JSON becomes a controlled null result. */
class JsonGuardSpec
{
  /** Run JSON guard cases. */
  static function main():Void
  {
    check(JsonGuard.parseOrNull('{"weekName":"Week 1"}') != null, 'valid object parses');
    check(JsonGuard.parseOrNull('[1,2,3]') != null, 'valid array parses');
    check(JsonGuard.parseOrNull('') == null, 'empty input rejected');
    check(JsonGuard.parseOrNull(null) == null, 'null input rejected');
    check(JsonGuard.parseOrNull('{ broken') == null, 'malformed input does not throw');
    check(JsonGuard.parseOrNull('{"weekName":') == null, 'truncated input does not throw');
    Sys.println('JsonGuardSpec: PASS');
  }

  /**
   * Require a condition to hold.
   * @param condition Condition under test.
   * @param label Failure description.
   * @throws On a failed assertion.
   */
  static function check(condition:Bool, label:String):Void
  {
    if (!condition) throw 'FAIL: $label';
  }
}
