/** Verifies Lua and Python character inspection callbacks stay in parity. */
class CharacterReadersSpec
{
  /** Assert one source contract. */
  static function check(condition:Bool, label:String):Void
  {
    if (!condition) throw 'Assertion failed: $label';
  }

  /** Run character inspection callback assertions. */
  static function main():Void
  {
    final lua:String = sys.io.File.getContent('source/psychlua/callbacks/GameCallbacks.hx');
    final python:String = sys.io.File.getContent('source/psychlua/pystdlib/PyCharacterLib.hx');
    for (name in ['getPlayingCharacterAnim', 'characterExists'])
    {
      check(lua.indexOf('registerFunction("' + name + '"') >= 0, 'Lua registers ' + name);
      check(python.indexOf('registerFunction("' + name + '"') >= 0, 'Python registers ' + name);
    }
    check(lua.indexOf('character.animation.curAnim.name') >= 0, 'Lua reads the active animation');
    check(python.indexOf('character.animation.curAnim.name') >= 0, 'Python reads the active animation');
    check(lua.indexOf("characterFileText(name, '__phoenix_missing_character__')") >= 0, 'Lua checks without default-character fallback');
    check(python.indexOf("characterFileText(name, '__phoenix_missing_character__')") >= 0, 'Python checks without default-character fallback');
    Sys.println('CharacterReadersSpec: PASS');
  }
}
