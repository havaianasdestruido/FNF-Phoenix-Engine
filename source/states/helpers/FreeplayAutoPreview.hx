package states.helpers;

import backend.ClientPrefs;
import backend.Paths;
import backend.FreeplayPreviewTiming;
import flixel.FlxG;
import flixel.sound.FlxSound;

/** Owns the single instrumental used for automatic Freeplay previews. */
class FreeplayAutoPreview
{
  /** The reusable preview channel. */
  var sound:FlxSound;
  /** Timing for the current selection. */
  final timing:FreeplayPreviewTiming = new FreeplayPreviewTiming();

  /** Create an idle preview controller. */
  public function new() {}

  /** Stop playback and arm the next selection. */
  public function reset():Void
  {
    stop();
    timing.reset();
  }

  /** Stop the preview channel if it is playing. */
  public function stop():Void
  {
    if (sound != null && sound.playing) sound.stop();
  }

  /** Return whether the automatic preview currently owns audio playback. */
  public function isPlaying():Bool
  {
    return sound != null && sound.playing;
  }

  /**
   * Start one preview after the selection settles and stop it at the duration limit.
   * @param elapsed Frame duration in seconds.
   * @param song Selected song name.
   * @param difficulty Selected difficulty suffix.
   */
  public function update(elapsed:Float, song:String, difficulty:String):Void
  {
    if (!ClientPrefs.freeplayAutoPreview || song == null)
    {
      reset();
      return;
    }
    final action = timing.update(elapsed, ClientPrefs.freeplayPreviewLength);
    if (action == FreeplayPreviewTiming.STOP) stop();
    if (action != FreeplayPreviewTiming.START) return;
    try
    {
      if (!Paths.instExists(song, difficulty)) return;
      final audio = Paths.inst(song, difficulty);
      if (audio == null) return;
      if (sound == null)
      {
        sound = new FlxSound();
        FlxG.sound.list.add(sound);
      }
      sound.loadEmbedded(audio);
      sound.volume = 0.7;
      sound.play();
      if (sound.playing && FlxG.sound.music != null) FlxG.sound.music.volume = 0;
    }
    catch (error:Dynamic) {}
  }

  /** Release the preview channel when Freeplay closes. */
  public function destroy():Void
  {
    if (sound != null)
    {
      FlxG.sound.list.remove(sound);
      sound.destroy();
      sound = null;
    }
  }
}
