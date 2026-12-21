/** Verifies script beat readers and cross-runtime beat/step publication. */
class ScriptBeatReadersSpec
{
  /** Assert one source contract. */
  static function check(condition:Bool, label:String):Void
  {
    if (!condition) throw 'Assertion failed: $label';
  }

  /** Run reader and publication contract assertions. */
  static function main():Void
  {
    final game:String = sys.io.File.getContent('source/psychlua/callbacks/GameCallbacks.hx');
    final play:String = sys.io.File.getContent('source/play/PlayState.hx');
    for (name in ['getBPM', 'getCurrentBeat', 'getCurrentStep', 'getScreenWidth', 'getScreenHeight', 'getScreenResolution', 'getPlayerCount'])
      check(game.indexOf('registerFunction("' + name + '"') >= 0, name + ' is registered');
    check(game.indexOf('return Conductor.bpm;') >= 0, 'BPM reads Conductor');
    check(game.indexOf('return [FlxG.width, FlxG.height];') >= 0, 'resolution is width then height');
    check(game.indexOf('return PlayState.instance.bothSides ? 2 : 1;') >= 0, 'player count follows active sides');
    check(play.indexOf("setOnScripts('curStep', curStep);") >= 0, 'step is published to every script runtime');
    check(play.indexOf("setOnScripts('curBeat', curBeat);") >= 0, 'beat is published to every script runtime');
    Sys.println('ScriptBeatReadersSpec: PASS');
  }
}
