import backend.SongClock;

/** Regression tests for the gameplay/audio clock at varying playback rates. */
class SongClockSpec
{
  /** Assert a finite value is within the expected tolerance. */
  static function near(actual:Float, expected:Float, tolerance:Float):Void
  {
    if (!Math.isFinite(actual) || Math.abs(actual - expected) > tolerance)
      throw 'Expected $expected, got $actual';
  }

  /** Exercise long sessions and corrections in both directions. */
  static function main():Void
  {
    for (rate in [0.5, 1.0, 1.5, 2.0])
    {
      var position = 0.0;
      var audio = 0.0;
      for (frame in 0...108000)
      {
        audio += 1000 / 60 * rate;
        position = SongClock.synchronize(position, 1 / 60, rate, audio);
      }
      near(position, audio, 0.001);
    }
    near(SongClock.synchronize(10000, 0.01, 1, 0), 10010 * Math.exp(-0.05) - 1000, 0.001);
    if (SongClock.synchronize(10000, 0.01, 1, 0) >= 10010 * Math.exp(-0.05))
      throw 'Clock must correct toward earlier audio';
    if (SongClock.synchronize(0, 0.01, 1, 10000) <= 10000 + (10 - 10000) * Math.exp(-0.05))
      throw 'Clock must correct toward later audio';
  }
}
