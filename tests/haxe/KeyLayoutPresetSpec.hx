import backend.KeyLayoutPreset;

/** Verifies lane preset replacement and preservation of unrelated controls. */
class KeyLayoutPresetSpec
{
  /** Run the preset regression cases. */
  static function main():Void
  {
    final bindings:Map<String, Array<String>> = ['accept' => ['ENTER'], 'note_left' => ['OLD']];
    final primary = ['D', 'F', 'J', 'K'];
    final arrows = ['LEFT', 'DOWN', 'UP', 'RIGHT'];
    check(KeyLayoutPreset.apply(bindings, primary, arrows), 'DFJK applies');
    for (index in 0...KeyLayoutPreset.LANES.length)
    {
      final keys = bindings.get(KeyLayoutPreset.LANES[index]);
      check(keys != null && keys.length == 2, 'two keys per lane');
      check(keys[0] == primary[index] && keys[1] == arrows[index], 'lane order');
    }
    check(bindings.get('accept')[0] == 'ENTER', 'unrelated binding preserved');
    check(KeyLayoutPreset.apply(bindings, ['A', 'S', 'W', 'D'], arrows), 'WASD applies');
    check(bindings.get('note_up')[0] == 'W', 'WASD up');
    check(!KeyLayoutPreset.apply(bindings, ['X'], arrows), 'short input rejected');
    check(!KeyLayoutPreset.apply(bindings, null, arrows), 'null input rejected');
    check(bindings.get('note_up')[0] == 'W', 'invalid input leaves bindings untouched');
    Sys.println('KeyLayoutPresetSpec: PASS');
  }

  /**
   * Require a condition to hold.
   * @param condition Condition under test.
   * @param label Description of the case.
   * @throws On a failed assertion.
   */
  static function check(condition:Bool, label:String):Void
  {
    if (!condition) throw 'FAIL: $label';
  }
}
