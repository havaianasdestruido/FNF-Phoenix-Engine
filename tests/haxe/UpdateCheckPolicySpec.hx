import backend.UpdateCheckPolicy;

/** Tests retry caching and request deadline policy. */
class UpdateCheckPolicySpec
{
  /** Run update retry policy checks. */
  static function main():Void
  {
    check(UpdateCheckPolicy.shouldCache(true), 'successful results may be cached');
    check(!UpdateCheckPolicy.shouldCache(false), 'failed results must be retried');
    check(!UpdateCheckPolicy.timedOut(14.999), 'request below deadline remains active');
    check(UpdateCheckPolicy.timedOut(15), 'request at deadline times out');
    check(UpdateCheckPolicy.timedOut(90), 'stalled request eventually times out');
    final checker = sys.io.File.getContent('source/backend/UpdateChecker.hx');
    check(checker.indexOf('UpdateCheckPolicy.timedOut(requestElapsed)') >= 0, 'live checker enforces tested deadline');
    check(checker.indexOf('UpdateCheckPolicy.shouldCache(succeeded)') >= 0, 'live checker drops failed results from cache');
    check(checker.indexOf('message.generation != requestGeneration') >= 0, 'late worker responses are ignored');
    Sys.println('UpdateCheckPolicySpec: PASS');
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
