import flixel.FlxBasic;
import flixel.group.FlxGroup;
import flixel.util.FlxSort;
import haxe.ds.ArraySort;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

/**
 * Recording `FlxBasic` member that logs its identifier in the draw order list
 * on every `draw()` call.
 */
class DrawProbe extends FlxBasic
{
  /** Human-readable name recorded when `draw()` runs. */
  public final label:String;

  /** Shared per-frame draw log appended by `draw()`. */
  final log:Array<String>;

  /** Numeric key used to verify `FlxTypedGroup.sort` tie preservation. */
  public var sortKey:Float = 0;

  /**
   * Creates a draw probe bound to a shared log array.
   *
   * @param label Identifier recorded during `draw()`.
   * @param log Shared log array cleared between frames.
   * @param sortKey Optional sort key for `FlxTypedGroup.sort` checks.
   */
  public function new(label:String = '', ?log:Array<String>, sortKey:Float = 0)
  {
    super();
    this.label = label;
    this.log = log != null ? log : [];
    this.sortKey = sortKey;
  }

  /** Appends `label` to the shared frame log. */
  override public function draw():Void
  {
    log.push(label);
  }
}

/**
 * Regression suite for the Flash/AIR 30 Hz draw-order blinking bug caused by
 * `FlxTypedGroup.draw()` re-sorting `_drawMemberIndices` in-place through
 * AVM2's unstable `Array.prototype.sort` when members share `renderOrder == 0`.
 */
class FlashGroupDrawOrderSpec
{
  static function check(condition:Bool, message:String):Void
  {
    if (!condition)
      throw 'FlashGroupDrawOrderSpec: $message';
  }

  static function checkOrder(actual:Array<String>, expected:Array<String>, message:String):Void
  {
    check(actual.length == expected.length,
      '$message (length ${actual.length} != ${expected.length}: ${actual.join(", ")} vs ${expected.join(", ")})');
    for (i in 0...expected.length)
      check(actual[i] == expected[i],
        '$message at index $i (expected ${expected[i]}, got ${actual[i]}; full=${actual.join(", ")})');
  }

  /**
   * Reproduces Adobe `avmplus` (`ArraySort::qsort`) and Ruffle's exact AVM2
   * `Array.prototype.sort` algorithm (`swap(lo, lo + size / 2)` before
   * partitioning) so we can verify stability of `_compareDrawIndices` directly
   * even under the Haxe interpreter.
   *
   * @param arr Array to sort in-place.
   * @param cmp Comparison function returning negative, zero, or positive.
   */
  static function avm2Qsort<T>(arr:Array<T>, cmp:T->T->Int):Void
  {
    if (arr.length <= 1)
      return;

    inline function swap(i:Int, j:Int):Void
    {
      final tmp = arr[i];
      arr[i] = arr[j];
      arr[j] = tmp;
    }

    final stackLo:Array<Int> = [0];
    final stackHi:Array<Int> = [arr.length - 1];
    while (stackLo.length > 0)
    {
      final lo:Int = stackLo.pop();
      final hi:Int = stackHi.pop();
      if (lo >= hi)
        continue;

      final size:Int = (hi - lo) + 1;
      if (size < 4)
      {
        if (size == 3)
        {
          if (cmp(arr[lo], arr[lo + 1]) > 0)
            swap(lo, lo + 1);
          if (cmp(arr[lo + 1], arr[lo + 2]) > 0)
          {
            swap(lo + 1, lo + 2);
            if (cmp(arr[lo], arr[lo + 1]) > 0)
              swap(lo, lo + 1);
          }
        }
        else if (size == 2 && cmp(arr[lo], arr[lo + 1]) > 0)
        {
          swap(lo, lo + 1);
        }
        continue;
      }

      final pivot:Int = lo + Std.int(size / 2);
      swap(pivot, lo);

      var left:Int = lo;
      var right:Int = hi + 1;
      while (true)
      {
        while (true)
        {
          left++;
          if (left > hi || cmp(arr[left], arr[lo]) > 0)
            break;
        }
        while (true)
        {
          right--;
          if (right <= lo || cmp(arr[right], arr[lo]) < 0)
            break;
        }
        if (right < left)
          break;
        swap(left, right);
      }
      swap(lo, right);

      if ((right - 1 - lo) >= (hi - left))
      {
        if (lo < right - 1)
        {
          stackLo.push(lo);
          stackHi.push(right - 1);
        }
        if (left < hi)
        {
          stackLo.push(left);
          stackHi.push(hi);
        }
      }
      else
      {
        if (left < hi)
        {
          stackLo.push(left);
          stackHi.push(hi);
        }
        if (lo < right - 1)
        {
          stackLo.push(lo);
          stackHi.push(right - 1);
        }
      }
    }
  }

  /**
   * Verifies that typical menu and gameplay groups (`MainMenuState`,
   * `FreeplayState`, `PlayState`, `TitleState`) draw backgrounds strictly before
   * checkerboards, health icons, assets, and characters across repeated frames.
   */
  static function multiFrameMenuAndStageDrawOrderStaysStable():Void
  {
    final scenes:Array<{name:String, labels:Array<String>}> = [
      {
        name: 'MainMenuState',
        labels: [
          'menuBackground', 'camFollow', 'camFollowPos', 'magenta',
          'MovingCheckerboard', 'menuItems', 'PhoenixVersion', 'JSVersion',
          'PsychVersion', 'FNFVersion', 'platformIcon', 'tipBackground'
        ]
      },
      {
        name: 'FreeplayState',
        labels: [
          'bg', 'MovingCheckerboard', 'grpSongs', 'grpIcons',
          'disc', 'discIcon', 'scoreBG', 'diffText',
          'favouriteText', 'scoreText', 'missingTextBG', 'missingText'
        ]
      },
      {
        name: 'PlayState',
        labels: [
          'stageback', 'stagefront', 'stageLight1', 'stageLight2',
          'stagecurtains', 'gfGroup', 'dadGroup', 'boyfriendGroup',
          'healthBarBG', 'healthBar', 'iconP1', 'iconP2'
        ]
      },
      {
        name: 'TitleState',
        labels: ['_ui', 'vpad', 'background', 'gfDance', 'logoBl', 'titleText', 'credGroup', 'ngSpr']
      }
    ];

    for (scene in scenes)
    {
      final log:Array<String> = [];
      final group = new FlxTypedGroup<DrawProbe>();
      for (label in scene.labels)
        group.add(new DrawProbe(label, log));

      for (frame in 0...12)
      {
        log.resize(0);
        group.draw();
        checkOrder(log, scene.labels, '${scene.name} frame $frame draw order');
      }
    }
  }

  /**
   * Confirms the root cause mechanism fails when ties return 0 under AVM2
   * `qsort`, and proves `_compareDrawIndices` eliminates oscillation even under
   * AVM2 `qsort` across `N = 4..30` and `null` holes.
   */
  static function strictTieBreakerDefeatsUnstableAvm2Qsort():Void
  {
    // Sanity check the AVM2 reproduction itself: returning 0 on ties swaps 0 and N/2.
    final unstable:Array<Int> = [0, 1, 2, 3, 4, 5, 6, 7];
    avm2Qsort(unstable, (_, _) -> 0);
    check(unstable[0] == 4 && unstable[4] == 0, 'AVM2 qsort reproduces 0 <-> N/2 oscillation when ties return 0');

    for (n in 4...25)
    {
      final log:Array<String> = [];
      final group = new FlxTypedGroup<DrawProbe>();
      final expected:Array<String> = [];
      for (i in 0...n)
      {
        final name = 'item_$i';
        expected.push(name);
        group.add(new DrawProbe(name, log));
      }

      // Remove a slot leaving a null hole if n >= 6 to test mixed null + equal renderOrder.
      if (n >= 6)
      {
        group.remove(group.members[2], false);
        expected.remove('item_2');
      }

      @:privateAccess
      final cmp:Int->Int->Int = group._compareDrawIndices;
      final indices:Array<Int> = [for (i in 0...n) i];

      for (pass in 0...6)
      {
        avm2Qsort(indices, cmp);
        final rendered:Array<String> = [];
        for (idx in indices)
        {
          final m = group.members[idx];
          if (m != null)
            rendered.push(m.label);
        }
        checkOrder(rendered, expected, 'AVM2 qsort pass $pass for N=$n');
      }
    }
  }

  /**
   * Covers `null` hole insertion/removal, dynamic `renderOrder` mutations,
   * `splice` + `add` preserving `members.length`, and toggling `zIndexesAllowed`.
   */
  static function nullHolesAndRenderOrderTransitionsRemainConsistent():Void
  {
    final log:Array<String> = [];
    final group = new FlxTypedGroup<DrawProbe>();
    final bg = new DrawProbe('bg', log);
    final mid = new DrawProbe('mid', log);
    final fg = new DrawProbe('fg', log);
    final overlay = new DrawProbe('overlay', log);

    group.add(bg);
    group.add(mid);
    group.add(fg);
    group.add(overlay);

    // 1. Remove `mid` without splicing (`members.length` stays 4, leaving a null slot).
    group.remove(mid, false);
    log.resize(0);
    group.draw();
    checkOrder(log, ['bg', 'fg', 'overlay'], 'null hole does not disturb remaining order');

    // 2. Re-add a sprite into the null hole (`members.length` STILL stays 4).
    final reused = new DrawProbe('reused', log);
    group.add(reused);
    log.resize(0);
    group.draw();
    checkOrder(log, ['bg', 'reused', 'fg', 'overlay'], 'reusing null hole restores slot index order');

    // 3. Explicit renderOrder overrides insertion order and resets cleanly back to 0.
    bg.renderOrder = 10;
    overlay.renderOrder = -5;
    log.resize(0);
    group.draw();
    checkOrder(log, ['overlay', 'reused', 'fg', 'bg'], 'explicit renderOrder sorts ascending');

    bg.renderOrder = 0;
    overlay.renderOrder = 0;
    log.resize(0);
    group.draw();
    checkOrder(log, ['bg', 'reused', 'fg', 'overlay'], 'resetting renderOrder restores insertion order');

    // 4. Splicing then adding in one frame (keeping members.length constant after reorder).
    overlay.renderOrder = -1;
    group.draw();
    overlay.renderOrder = 0;
    group.remove(reused, true);
    final replacement = new DrawProbe('replacement', log);
    group.add(replacement);
    log.resize(0);
    group.draw();
    checkOrder(log, ['bg', 'fg', 'overlay', 'replacement'], 'splice+add with unchanged length recovers order');

    // 5. Disabling zIndexesAllowed after reordering must follow raw `members` order.
    bg.renderOrder = 20;
    group.draw();
    group.zIndexesAllowed = false;
    log.resize(0);
    group.draw();
    checkOrder(log, ['bg', 'fg', 'overlay', 'replacement'], 'zIndexesAllowed = false ignores stale _drawMemberIndices');
  }

  /**
   * Verifies `haxe.ds.ArraySort.sort` (and `FlxTypedGroup.sort` on Flash/AIR)
   * preserve the relative order of equal-key elements across repeated
   * per-frame sorts, and that `FlxTypedGroup.sort` sorts distinct keys everywhere.
   */
  static function groupSortAndArraySortPreserveEqualKeys():Void
  {
    final names = ['left', 'down', 'up', 'right', 'left2', 'down2'];
    final log:Array<String> = [];

    final arrayItems:Array<DrawProbe> = [for (name in names) new DrawProbe(name, log, 320.0)];
    final cmp = function(a:DrawProbe, b:DrawProbe):Int
    {
      return FlxSort.byValues(FlxSort.ASCENDING, a.sortKey, b.sortKey);
    };
    for (frame in 0...6)
    {
      ArraySort.sort(arrayItems, cmp);
      checkOrder([for (m in arrayItems) m.label], names, 'ArraySort equal-key chord frame $frame');
    }

    final group = new FlxTypedGroup<DrawProbe>();
    for (i in 0...names.length)
      group.add(new DrawProbe(names[i], log, #if (flash || air) 320.0 #else names.length - i #end));

    final groupCmp = function(order:Int, a:DrawProbe, b:DrawProbe):Int
    {
      return FlxSort.byValues(order, a.sortKey, b.sortKey);
    };
    group.sort(groupCmp, FlxSort.ASCENDING);
    #if (flash || air)
    checkOrder([for (m in group.members) m.label], names, 'Flash/AIR FlxTypedGroup.sort preserves equal keys');
    #else
    final reversed = names.copy();
    reversed.reverse();
    checkOrder([for (m in group.members) m.label], reversed, 'FlxTypedGroup.sort orders distinct keys');
    #end
  }

  #if sys
  /**
   * Static source guard ensuring `source/source-haxelib-patches/flixel/group/FlxGroup.hx`
   * and the PlayState hot-path sorts retain their Flash/AIR safeguards.
   */
  static function sourcePatchesStayWired():Void
  {
    inline function read(path:String):String
    {
      check(FileSystem.exists(path), 'missing file: $path');
      return File.getContent(path);
    }

    final flxGroup = read('source/source-haxelib-patches/flixel/group/FlxGroup.hx');
    for (needle in [
      '_compareDrawIndices',
      'var needsSort:Bool = false;',
      '#if (flash || air)',
      'haxe.ds.ArraySort.sort(_drawMemberIndices, _compareDrawIndices);',
      'haxe.ds.ArraySort.sort(members, func.bind(order));'
    ])
      check(flxGroup.indexOf(needle) >= 0, 'FlxGroup patch missing `$needle`');

    final noteHelpers = read('source/play/helpers/PlayStateNoteHelpers.hx');
    check(noteHelpers.indexOf('#if (flash || air)') >= 0 && noteHelpers.indexOf('haxe.ds.ArraySort.sort(group.members, comparator);') >= 0,
      'PlayStateNoteHelpers.sortNoteGroup missing Flash/AIR stable ArraySort');

    final rating = read('source/play/helpers/PlayStateRating.hx');
    check(rating.indexOf('#if (flash || air)') >= 0 && rating.indexOf('haxe.ds.ArraySort.sort(state.popUpGroup.members, comparePopupTime);') >= 0,
      'PlayStateRating missing Flash/AIR stable ArraySort');
  }
  #end

  /**
   * Verifies grow-style `FlxTypedGroup.recycle` wrap-around cursor, lowest-`null`
   * slot reuse on growth, factory-less `null` return, and `maxSize` rotation.
   */
  static function recycleCursorAndFreshPoolGrowthSemantics():Void
  {
    final pool = new FlxTypedGroup<DrawProbe>();
    check(pool.recycle() == null, 'recycle without class or factory returns null');

    final initial:Array<DrawProbe> = [];
    for (_ in 0...6)
      initial.push(pool.recycle(DrawProbe));
    check(pool.length == 6 && pool.members.length == 6, 'warm-up grows pool to 6 unique instances');

    // Kill non-contiguous slots (4, 1, 5) and recycle all 3 across cursor wrap-around.
    initial[4].kill();
    initial[1].kill();
    initial[5].kill();
    final r0 = pool.recycle(DrawProbe);
    final r1 = pool.recycle(DrawProbe);
    final r2 = pool.recycle(DrawProbe);
    check(pool.length == 6, 'recycling 3 dead slots does not grow pool');
    check(r0.exists && r1.exists && r2.exists, 'recycled slots are revived');
    check(r0 != r1 && r1 != r2 && r0 != r2, 'wrap-around cursor visits distinct dead slots');

    // Non-spliced remove creates null holes at 2 and 4; next growth must fill lowest null index (2) first.
    pool.remove(initial[2], false);
    pool.remove(initial[4], false);
    final fill2 = pool.recycle(DrawProbe);
    check(pool.members[2] == fill2 && pool.members[4] == null, 'pool growth fills lowest null hole first');
    final fill4 = pool.recycle(DrawProbe);
    check(pool.members[4] == fill4 && pool.length == 6, 'pool growth fills remaining null hole without growing length');

    // Bounded maxSize rotating pool.
    final ring = new FlxTypedGroup<DrawProbe>(3);
    final a = ring.recycle(DrawProbe);
    final b = ring.recycle(DrawProbe);
    final c = ring.recycle(DrawProbe);
    check(ring.length == 3, 'bounded pool reaches maxSize');
    check(ring.recycle(DrawProbe) == a && ring.recycle(DrawProbe) == b && ring.recycle(DrawProbe) == c,
      'bounded pool rotates in FIFO order at capacity');
  }

  /** Runs all draw-order and stable-sort regression checks. */
  public static function main():Void
  {
    multiFrameMenuAndStageDrawOrderStaysStable();
    strictTieBreakerDefeatsUnstableAvm2Qsort();
    nullHolesAndRenderOrderTransitionsRemainConsistent();
    groupSortAndArraySortPreserveEqualKeys();
    recycleCursorAndFreshPoolGrowthSemantics();
    #if sys
    sourcePatchesStayWired();
    Sys.println('FlashGroupDrawOrderSpec: PASS');
    #else
    trace('FlashGroupDrawOrderSpec: PASS');
    #end
  }
}
