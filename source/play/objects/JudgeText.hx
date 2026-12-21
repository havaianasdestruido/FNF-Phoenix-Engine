package play.objects;

import backend.ClientPrefs;
import play.PlayState;
import play.helpers.HitTiming;

typedef JudgeTextProperties =
{
  combo:Float,
  rating:String,
  miss:Bool,
  /** `HitTiming.EARLY` / `LATE` / `NONE`; drawn only with `earlyLateRatings`. */
  timing:String,
  /** Whether the rating label is enabled for this hit. */
  ?showRating:Bool,
  playbackRate:Float
}

class JudgeText extends FlxText
{
  public static var instance:JudgeText = null;

  private var camHUD:FlxCamera = null;

  public function new(camHUD:FlxCamera)
  {
    super(0, 0, 0, "");

    if (instance != null) throw "Cannot initiate another JudgeText with one already existing!";

    this.camHUD = camHUD;

    cameras = [camHUD ??= FlxG.camera];
    scrollFactor.set();
    active = false;
    visible = false;

    instance = this;

    applyStyle();
    applyPosition();
  }

  function applyStyle()
  {
    final font = switch (ClientPrefs.scoreStyle)
    {
      case 'Tails Gets Trolled V4': Paths.font('calibri.ttf');
      case 'Dave and Bambi': Paths.font('comic.ttf');
      case 'Doki Doki+': Paths.font('Aller_rg.ttf');
      default: Paths.font('vcr.ttf');
    }

    setFormat(font, 20, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
  }

  function applyPosition()
  {
    x = 408 + 250;
    y = 290 - 25;

    if (PlayState.isPixelStage)
    {
      x = 408 + 260;
      y = 290 + 20;
    }

    x += ClientPrefs.comboOffset[0];
    y -= ClientPrefs.comboOffset[1];
  }

  public function showHit(p:Null<JudgeTextProperties>)
  {
    if ((!ClientPrefs.ratingPopups && !ClientPrefs.comboPopups) || !ClientPrefs.simplePopups || ClientPrefs.hideHud)
      return;

    FlxTween.cancelTweensOf(this);
    FlxTween.cancelTweensOf(scale);

    visible = true;
    alpha = 1;

    screenCenter(X);

    y = !ClientPrefs.downScroll ? PlayState?.instance?.botplayTxt?.y + 60 : PlayState?.instance?.botplayTxt?.y - 60;

    applyRatingText(p.rating, p.combo, p.miss, p.timing, p.showRating != false);

    scale.set(1.075, 1.075);

    FlxTween.tween(scale, {x: 1, y: 1}, 0.1 / p.playbackRate, {
      onComplete: function(_) {
        FlxTween.tween(scale, {x: 0, y: 0}, 0.1 / p.playbackRate, {
          startDelay: 1.0 / p.playbackRate,
          onComplete: function(_) visible = false
        });
      }
    });
  }

  /** Updates the popup text and color for a judged note.
   * @param rating Judgment name.
   * @param combo Current combo count.
   * @param miss Whether the note was missed.
   * @param timing Early or late classification.
   * @param showRating Whether the rating label should appear.
   */
  function applyRatingText(rating:String, combo:Float, miss:Bool, timing:String = HitTiming.NONE, showRating:Bool = true)
  {
    if (miss)
    {
      color = ClientPrefs.doidoMisses ? MissCounter.RED : FlxColor.fromRGB(204, 66, 66);
      final label:String = showRating && ClientPrefs.missRating ? PlayState.instance.hitStrings[5] : '';
      text = popupText(label, combo, showRating);
      return;
    }

    // Mic'd Up! port: the simple popup can carry the Early/Late word too, since
    // it is the only rating shown when `simplePopups` is on.
    final timingSuffix:String = HitTiming.isTiming(timing) ? ' (' + HitTiming.label(timing) + ')' : '';

    switch (rating)
    {
      case 'perfect':
        color = FlxColor.YELLOW;
        text = popupText(PlayState.instance.hitStrings[0] + timingSuffix, combo, showRating);
      case 'sick':
        color = FlxColor.CYAN;
        text = popupText(PlayState.instance.hitStrings[1] + timingSuffix, combo, showRating);
      case 'good':
        color = FlxColor.LIME;
        text = popupText(PlayState.instance.hitStrings[2] + timingSuffix, combo, showRating);
      case 'bad':
        color = FlxColor.ORANGE;
        text = popupText(PlayState.instance.hitStrings[3] + timingSuffix, combo, showRating);
      case 'crap':
        color = FlxColor.RED;
        text = popupText(PlayState.instance.hitStrings[4] + timingSuffix, combo, showRating);
      default:
        color = MissCounter.color(combo, ClientPrefs.doidoMisses);
        text = popupText('', combo, false);
    }
  }

  /** Formats the independently enabled rating and combo lines.
   * @param label Rating text for the current hit.
   * @param combo Combo value for the current hit.
   * @param showRating Whether the rating label should appear.
   * @return Text displayed in the popup.
   */
  function popupText(label:String, combo:Float, showRating:Bool):String
  {
    return PopupLines.format(label, PlayState.formatNumber(combo), showRating, ClientPrefs.comboPopups);
  }

  override function destroy()
  {
    super.destroy();
    if (instance == this) instance = null;
  }
}
