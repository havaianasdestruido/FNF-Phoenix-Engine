import backend.ModPathPolicy;

/** Covers traversal and absolute-path rejection for mod filesystem lookups. */
class ModPathTraversalSpec
{
  /** Run path-policy cases used by Paths.modFolders. */
  static function main():Void
  {
    check(ModPathPolicy.normalizeRelative('data/song/chart.json') == 'data/song/chart.json', 'normal relative chart path');
    check(ModPathPolicy.normalizeRelative('..\\outside.json') == null, 'Windows traversal rejected');
    check(ModPathPolicy.normalizeRelative('../outside.json') == null, 'POSIX traversal rejected');
    check(ModPathPolicy.normalizeRelative('C:/outside.json') == null, 'drive absolute path rejected');
    check(ModPathPolicy.normalizeRelative('/outside.json') == null, 'root absolute path rejected');
    check(ModPathPolicy.resolveInside('safe-mod', 'data/song/chart.json') == 'safe-mod/data/song/chart.json', 'safe mod lookup');
    check(ModPathPolicy.resolveInside('../outside', 'data/chart.json') == null, 'unsafe mod folder rejected');
    check(ModPathPolicy.resolveInside('safe-mod', '../outside.json') == null, 'lookup cannot leave mod folder');
    Sys.println('ModPathTraversalSpec: PASS');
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
