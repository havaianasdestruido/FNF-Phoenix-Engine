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
    check(ModPathPolicy.isSafeSingleSegment('week1'), 'safe week identifier accepted');
    check(!ModPathPolicy.isSafeSingleSegment('../week1'), 'week traversal rejected');
    check(!ModPathPolicy.isSafeSingleSegment('folder/week1'), 'nested week identifier rejected');
    check(!ModPathPolicy.isSafeSingleSegment('C:week1'), 'drive-relative week identifier rejected');
    check(ModPathPolicy.resolveInside('safe-mod', 'data/song/chart.json') == 'safe-mod/data/song/chart.json', 'safe mod lookup');
    check(ModPathPolicy.resolveInside('../outside', 'data/chart.json') == null, 'unsafe mod folder rejected');
    check(ModPathPolicy.resolveInside('safe-mod', '../outside.json') == null, 'lookup cannot leave mod folder');
    final pathsSource = sys.io.File.getContent('source/backend/Paths.hx');
    final weekSource = sys.io.File.getContent('source/backend/WeekData.hx');
    final utilSource = sys.io.File.getContent('source/backend/CoolUtil.hx');
    check(pathsSource.indexOf('ModPathPolicy.normalizeRelative(key)') >= 0, 'Paths.mods validates before joining');
    check(weekSource.indexOf('ModPathPolicy.isSafeSingleSegment(daWeek)') >= 0, 'weekList entries validate before file lookup');
    check(weekSource.indexOf('ModPathPolicy.isSafeFolderName(data.folder)') >= 0, 'week mod folder validates before activation');
    check(utilSource.indexOf('ModPathPolicy.isSafeRelative(path.substr(5))') >= 0, 'CoolUtil validates mod paths before filesystem access');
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
