/** Verifies HScript replaces Lua state closures with runtime neutral achievement APIs. */
class AchievementScriptParitySpec
{
  /** Assert one registered callback contract. */
  static function check(condition:Bool, label:String):Void
  {
    if (!condition) throw 'Assertion failed: $label';
  }

  /** Run achievement callback parity assertions. */
  static function main():Void
  {
    final source:String = sys.io.File.getContent('source/psychlua/HScript.hx');
    final names:Array<String> = [
      'getAchievementScore', 'setAchievementScore', 'addAchievementScore',
      'unlockAchievement', 'isAchievementUnlocked', 'achievementExists'
    ];
    check(source.indexOf('#if ACHIEVEMENTS_ALLOWED') >= 0, 'achievement API is feature gated');
    for (name in names)
      check(source.indexOf("set('" + name + "', Achievements.") >= 0, name + ' uses backend callback');
    Sys.println('AchievementScriptParitySpec: PASS');
  }
}
