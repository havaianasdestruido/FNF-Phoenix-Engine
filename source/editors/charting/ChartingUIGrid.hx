package editors.charting;

import backend.ClientPrefs;
import backend.Conductor;
import backend.CoolUtil;
import backend.DiscordClient;
import backend.Paths;
import data.Section.SwagSection;
import editors.ChartingState;
import editors.charting.AttachedFlxText;
import objects.Note;
import play.PlayState;

import shaders.CrossFade;

@:access(editors.ChartingState)
@:access(backend.MusicBeatState)
class ChartingUIGrid
{
  /**
   * Returns (and lazily rebuilds when invalidated or resized) the cumulative
   * section-step prefix table for `state._song.notes`.
   *
   * @param state Active chart editor state.
   * @return Prefix step table for `O(1)` section-step and `O(log S)` section-index lookups.
   */
  static function ensureSectionPrefix(state:ChartingState):Array<Int>
  {
    final notes:Array<SwagSection> = state._song != null ? state._song.notes : null;
    if (notes == null)
    {
      state.sectionStepPrefix = null;
      state.sectionStepPrefixSource = null;
      return [0];
    }
    var prefix:Array<Int> = state.sectionStepPrefix;
    final curSec:Int = ChartingState.curSec;
    final validCurrent:Bool = prefix != null
      && state.sectionStepPrefixSource == notes
      && prefix.length == notes.length + 1
      && (curSec < 0 || curSec >= notes.length || (prefix[curSec + 1] - prefix[curSec]) == ChartingTiming.sectionStepCount(notes[curSec]));
    if (!validCurrent)
    {
      prefix = ChartingTiming.buildSectionStepPrefix(cast notes);
      state.sectionStepPrefix = prefix;
      state.sectionStepPrefixSource = notes;
    }
    return prefix;
  }

  /**
   * Returns the absolute song time at a chart section boundary. The relative
   * overload keeps the existing callers concise; timing itself is calculated
   * from cumulative section steps and the current Conductor BPM map.
   *
   * @param state Active chart editor state.
   * @param add Relative section offset from `ChartingState.curSec`.
   * @return Section start time in milliseconds.
   */
  public static function sectionStartTime(state:ChartingState, add:Int = 0):Float
  {
    return sectionStartTimeAt(state, ChartingState.curSec + add);
  }

  /**
   * Returns the start time of `section` in `O(log B)` using the cached step prefix.
   *
   * @param state Active chart editor state.
   * @param section Target section index.
   * @return Section start time in milliseconds.
   */
  public static function sectionStartTimeAt(state:ChartingState, section:Int):Float
  {
    return ChartingTiming.sectionStartTimeWithPrefix(ensureSectionPrefix(state), cast Conductor.bpmChangeMap, state._song.bpm, section);
  }

  /**
   * Returns the section containing playback `time` in `O(log B + log S)`.
   *
   * @param state Active chart editor state.
   * @param time Playback time in milliseconds.
   * @return Section index containing `time`.
   */
  public static function sectionIndexAtTime(state:ChartingState, time:Float):Int
  {
    return ChartingTiming.sectionIndexAtTimeWithPrefix(ensureSectionPrefix(state), cast Conductor.bpmChangeMap, state._song.bpm, time);
  }

  /**
   * Returns the duration of `section` in milliseconds in `O(log B)`.
   *
   * @param state Active chart editor state.
   * @param section Target section index.
   * @return Section duration in milliseconds.
   */
  public static function sectionDuration(state:ChartingState, section:Int):Float
  {
    return ChartingTiming.sectionDurationWithPrefix(ensureSectionPrefix(state), cast Conductor.bpmChangeMap, state._song.bpm, section);
  }

  public static function getSectionBeats(state:ChartingState, ?section:Null<Int> = null):Float
  {
    if (section == null) section = ChartingState.curSec;
    var val:Null<Float> = null;

    if (state._song.notes[section] != null) val = state._song.notes[section].sectionBeats;
    return val != null && !Math.isNaN(val) && val > 0 ? val : 4;
  }

  public static function addSection(state:ChartingState, sectionBeats:Float = 4):Void
  {
    var sec:SwagSection =
      {
        sectionBeats: (state._song.notes[ChartingState.curSec] != null ? state.getSectionBeats() : sectionBeats),
        bpm: state._song.bpm,
        changeBPM: false,
        mustHitSection: (state._song.notes[ChartingState.curSec] != null ? state._song.notes[ChartingState.curSec].mustHitSection : true),
        gfSection: false,
        sectionNotes: [],
        typeOfSection: 0,
        altAnim: false,
			  crossFade: false
      };

    state._song.notes.push(sec);
    state.rebuildBPMMap();
  }

  public static function getStrumTime(state:ChartingState, yPos:Float):Float
  {
    var gridHeight:Float = state.gridBG.height;
    var duration:Float = sectionDuration(state, ChartingState.curSec);
    if (gridHeight <= 0 || duration <= 0) return 0;

    return (yPos - state.gridBG.y) / gridHeight * duration;
  }

  public static function getYfromStrum(state:ChartingState, strumTime:Float):Float
  {
    var duration:Float = sectionDuration(state, ChartingState.curSec);
    if (duration <= 0) return state.gridBG.y;

    return state.gridBG.y + (strumTime / duration) * state.gridBG.height;
  }

  public static function getYfromStrumNotes(state:ChartingState, strumTime:Float, beats:Float, section:Int, sectionTop:Float):Float
  {
    var duration:Float = sectionDuration(state, section);
    if (duration <= 0) return sectionTop;

    var sectionHeight:Float = ChartingState.GRID_SIZE * beats * 4 * state.zoomList[state.curZoom];
    return sectionTop + sectionHeight * (strumTime / duration);
  }

  /**
   * Updates `state.strumLine.y` for the current Conductor position without
   * recomputing `sectionDuration` twice.
   *
   * @param state Active chart editor state.
   */
  public static function strumLineUpdateY(state:ChartingState)
  {
    var timeIntoSection:Float = Conductor.songPosition - sectionStartTime(state);
    var duration:Float = sectionDuration(state, ChartingState.curSec);
    if (duration > 0)
    {
      timeIntoSection = FlxMath.bound(timeIntoSection, 0, duration);
      state.strumLine.y = state.gridBG.y + (timeIntoSection / duration) * state.gridBG.height;
    } else
    {
      state.strumLine.y = state.gridBG.y;
    }
  }

  public static function updateZoom(state:ChartingState)
  {
    var daZoom:Float = state.zoomList[state.curZoom];
    var zoomThing:String = '1 / ' + daZoom;
    if (daZoom < 1) zoomThing = Math.round(1 / daZoom) + ' / 1';
    state.zoomTxt.text = 'Zoom: ' + zoomThing;
    state.reloadGridLayer();
  }

  public static function reloadGridLayer(state:ChartingState)
  {
    var curBeats:Float = state.getSectionBeats();
    var hasNextSec:Bool = state.sectionStartTime(1) <= FlxG.sound.music.length;
    var nextBeats:Float = hasNextSec ? state.getSectionBeats(ChartingState.curSec + 1) : 0;

    if (state.gridBG != null && state.gridLayer != null && state.curZoom == state.lastGridZoom && curBeats == state.lastGridBeats && nextBeats == state.lastGridBeatsNext
      && state.showTheGrid == state.lastGridShow && ChartingState.vortex == state.lastGridVortex && hasNextSec == state.lastGridHasNext && Std.int(state.gridBG.height) == state.lastGridBGHeight)
    {
      state.lastSecBeats = curBeats;
      state.lastSecBeatsNext = nextBeats;
      return;
    }

    state.gridLayer.clear();
    if (state.showTheGrid) state.gridBG = FlxGridOverlay.create(ChartingState.GRID_SIZE, ChartingState.GRID_SIZE, ChartingState.GRID_SIZE * 9, Std.int(ChartingState.GRID_SIZE * curBeats * 4 * state.zoomList[state.curZoom]));
    else
      state.gridBG = new FlxSprite().makeGraphic(Std.int(ChartingState.GRID_SIZE * 9), Std.int(ChartingState.GRID_SIZE * curBeats * 4 * state.zoomList[state.curZoom]), 0xffe7e6e6);

    #if (desktop && !air)
    if (FlxG.save.data.chart_waveformInst || FlxG.save.data.chart_waveformVoices || FlxG.save.data.chart_waveformOppVoices)
    {
      state.updateWaveform();
    }
    #end

    var leHeight:Int = Std.int(state.gridBG.height);
    var foundNextSec:Bool = false;
    if (hasNextSec)
    {
      if (state.showTheGrid)
      {
        // If state.showTheGrid is enabled, create a grid overlay for the next section
        var nextHeight:Int = Std.int(ChartingState.GRID_SIZE * nextBeats * 4 * state.zoomList[state.curZoom]);
        if (nextHeight == Std.int(state.gridBG.height))
        {
          state.nextGridBG = new FlxSprite(state.gridBG.x, state.gridBG.height, state.gridBG.graphic);
        } else
        {
          state.nextGridBG = FlxGridOverlay.create(ChartingState.GRID_SIZE, ChartingState.GRID_SIZE, ChartingState.GRID_SIZE * 9, nextHeight);
        }
        leHeight = Std.int(state.gridBG.height + state.nextGridBG.height);
        foundNextSec = true;
      } else
      { // Else, make a simple gray graphic
        state.nextGridBG = new FlxSprite().makeGraphic(1, 1, FlxColor.TRANSPARENT);
      }
    }
    if (foundNextSec) state.nextGridBG.y = state.gridBG.height;

    if (state.nextGridBG != null) state.gridLayer.add(state.nextGridBG);
    state.gridLayer.add(state.gridBG);

    if (foundNextSec)
    {
      var gridBlack:FlxSprite = new FlxSprite(0, state.gridBG.height).makeGraphic(Std.int(ChartingState.GRID_SIZE * 9), Std.int(state.nextGridBG.height), FlxColor.BLACK);
      gridBlack.alpha = 0.4;
      state.gridLayer.add(gridBlack);
    }

    var gridBlackLine:FlxSprite = new FlxSprite(state.gridBG.x + state.gridBG.width - (ChartingState.GRID_SIZE * 4)).makeGraphic(2, leHeight, FlxColor.BLACK);
    state.gridLayer.add(gridBlackLine);

    for (i in 1...4)
    {
      var beatsep1:FlxSprite = new FlxSprite(state.gridBG.x, (ChartingState.GRID_SIZE * (4 * state.curZoom)) * i).makeGraphic(Std.int(state.gridBG.width), 1, 0x44FF0000);
      if (ChartingState.vortex)
      {
        state.gridLayer.add(beatsep1);
      }
    }

    var gridBlackLine:FlxSprite = new FlxSprite(state.gridBG.x + ChartingState.GRID_SIZE).makeGraphic(2, leHeight, FlxColor.BLACK);
    state.gridLayer.add(gridBlackLine);
    state.updateGrid(false);

    state.lastSecBeats = curBeats;
    state.lastSecBeatsNext = nextBeats;
    state.lastGridZoom = state.curZoom;
    state.lastGridBeats = curBeats;
    state.lastGridBeatsNext = nextBeats;
    state.lastGridShow = state.showTheGrid;
    state.lastGridVortex = ChartingState.vortex;
    state.lastGridHasNext = hasNextSec;
    state.lastGridBGHeight = Std.int(state.gridBG.height);
  }

  /**
   * Constructs and positions a rendered grid `Note` sprite for `i`.
   *
   * @param state Active chart editor state.
   * @param i Raw chart note/event tuple.
   * @param isNextSection Whether `i` belongs to `curSec + 1`.
   * @return Configured `Note` sprite.
   */
  public static function setupNoteData(state:ChartingState, i:Array<Dynamic>, isNextSection:Bool):Note
  {
    var sectionIndex:Int = ChartingState.curSec + (isNextSection ? 1 : 0);
    var beats:Float = state.getSectionBeats(sectionIndex);
    var sectionStart:Float = sectionStartTimeAt(state, sectionIndex);
    var duration:Float = sectionDuration(state, sectionIndex);
    var sectionTop:Float = state.gridBG.y + (isNextSection ? state.gridBG.height : 0);
    return buildGridNote(state, i, isNextSection, beats, sectionStart, duration, sectionTop);
  }

  static function buildGridNote(state:ChartingState, i:Array<Dynamic>, isNextSection:Bool, beats:Float, sectionStart:Float, duration:Float,
      sectionTop:Float):Note
  {
    var daNoteInfo = i[1];
    var daStrumTime = i[0];
    var daSus:Dynamic = i[2];

    var note:Note = new Note(daStrumTime, daNoteInfo % 4);
    note.strumTime = daStrumTime;
    note.noteData = daNoteInfo % 4;
    if (daSus != null)
    { // Common note
      if (!Std.isOfType(i[3], String)) // Convert old note type to new note type format
      {
        i[3] = state.noteTypeIntMap.get(i[3]);
      }
      if (i.length > 3 && (i[3] == null || i[3].length < 1))
      {
        i.remove(i[3]);
      }
      note.sustainLength = daSus;
      note.noteType = i[3];
      note.animation.play(Note.colArray[daNoteInfo % 4] + 'Scroll');
      if (ClientPrefs.enableColorShader) note.updateRGBColors();
    } else
    { // Event note
      note.loadGraphic(Paths.image('eventArrow'));
      note.eventName = state.getEventName(i[1]);
      note.eventLength = i[1].length;
      if (i[1].length < 2)
      {
        note.eventVal1 = i[1][0][1];
        note.eventVal2 = i[1][0][2];
      }
      note.noteData = -1;
      daNoteInfo = -1;
      note.useRGBShader = false;
    }

    note.setGraphicSize(ChartingState.GRID_SIZE, ChartingState.GRID_SIZE);
    note.updateHitbox();
    note.x = Math.floor(daNoteInfo * ChartingState.GRID_SIZE) + ChartingState.GRID_SIZE;
    if (isNextSection && state._song.notes[ChartingState.curSec].mustHitSection != state._song.notes[ChartingState.curSec + 1].mustHitSection)
    {
      if (daNoteInfo > 3)
      {
        note.x -= ChartingState.GRID_SIZE * 4;
      } else if (daSus != null)
      {
        note.x += ChartingState.GRID_SIZE * 4;
      }
    }

    if (duration > 0)
    {
      var sectionHeight:Float = ChartingState.GRID_SIZE * beats * 4 * state.zoomList[state.curZoom];
      note.y = sectionTop + sectionHeight * ((daStrumTime - sectionStart) / duration);
    } else
    {
      note.y = sectionTop;
    }
    if (note.y < -150) note.y = -150;
    return note;
  }

  public static function getEventName(names:Array<Dynamic>):String
  {
    var retStr:String = '';
    var addedOne:Bool = false;
    for (i in 0...names.length)
    {
      if (addedOne) retStr += ', ';
      retStr += names[i][0];
      addedOne = true;
    }
    return retStr;
  }

  /**
   * Builds a sustain-tail sprite for `note` in `section`.
   *
   * @param state Active chart editor state.
   * @param note Parent grid note sprite.
   * @param section Section index containing `note`.
   * @return Sustain bar sprite.
   */
  public static function setupSusNote(state:ChartingState, note:Note, section:Int):FlxSprite
  {
    var stepCrochet:Float = ChartingTiming.stepCrochetAtSectionWithPrefix(ensureSectionPrefix(state), cast Conductor.bpmChangeMap, state._song.bpm, section);
    return buildSusSprite(state, note, stepCrochet);
  }

  static function buildSusSprite(state:ChartingState, note:Note, stepCrochet:Float):FlxSprite
  {
    var height:Int = Math.floor((note.sustainLength / stepCrochet) * ChartingState.GRID_SIZE * state.zoomList[state.curZoom]
      + (ChartingState.GRID_SIZE * state.zoomList[state.curZoom])
      - ChartingState.GRID_SIZE / 2);
    var minHeight:Int = Std.int((ChartingState.GRID_SIZE * state.zoomList[state.curZoom] / 2) + ChartingState.GRID_SIZE / 2);
    if (height < minHeight) height = minHeight;
    if (height < 1) height = 1; // Prevents error of invalid height

    var color:FlxColor = objects.NoteColors.laneRGB(note.noteData, PlayState.isPixelStage)[0];

    if (note.noteType == "Hurt Note") color = CoolUtil.dominantColor(note); // Make black if hurt note

    var spr:FlxSprite = new FlxSprite(note.x + (ChartingState.GRID_SIZE * 0.5) - 4, note.y + ChartingState.GRID_SIZE / 2).makeGraphic(8, height, color);
    if (note.noteType != 'Hurt Note')
    {
      spr.color = color;
    }
    return spr;
  }

  static function destroyAndClearGroup<T:flixel.FlxBasic>(group:flixel.group.FlxGroup.FlxTypedGroup<T>):Void
  {
    final members:Array<T> = group.members;
    for (i in 0...members.length)
    {
      final member:T = members[i];
      if (member != null)
        member.destroy();
    }
    group.clear();
  }

  static function pruneEventNotes(group:flixel.group.FlxGroup.FlxTypedGroup<Note>):Void
  {
    final members:Array<Note> = group.members;
    final len:Int = members.length;
    var write:Int = 0;
    var aliveCount:Int = 0;
    for (read in 0...len)
    {
      final note:Note = members[read];
      if (note != null && note.noteData == -1)
      {
        note.destroy();
      } else
      {
        if (write != read)
          members[write] = note;
        if (note != null)
          aliveCount++;
        write++;
      }
    }
    if (write < len)
    {
      members.resize(write);
      @:privateAccess group.length = aliveCount;
    }
  }

  /**
   * Rebuilds the rendered note, sustain, note-type, and event sprites for the
   * current (and optionally next) chart section in linear `O(N_rendered)` time.
   *
   * @param state Active chart editor state.
   * @param andNext Whether to also rebuild `curSec + 1` preview sprites.
   * @param onlyEvents Whether to refresh only event markers while keeping notes intact.
   */
  public static function updateGrid(state:ChartingState, ?andNext:Bool = true, ?onlyEvents:Bool = false):Void
  {
    destroyAndClearGroup(state.curRenderedEventText);
    state.curRenderedSustains.clear();

    final prefix:Array<Int> = ensureSectionPrefix(state);
    final bpmMap:Array<Dynamic> = cast Conductor.bpmChangeMap;
    final songBpm:Float = state._song.bpm;
    final curSec:Int = ChartingState.curSec;
    final curStart:Float = ChartingTiming.sectionStartTimeWithPrefix(prefix, bpmMap, songBpm, curSec);
    final nextStart:Float = ChartingTiming.sectionStartTimeWithPrefix(prefix, bpmMap, songBpm, curSec + 1);
    final curDuration:Float = curSec >= 0 && curSec < state._song.notes.length ? nextStart - curStart : 0;
    final curBeats:Float = state.getSectionBeats(curSec);
    final curTop:Float = state.gridBG.y;

    var noteCap:Int = ClientPrefs.maxNotes;
    var totalGridNotes:Int = 0;
    var shownGridNotes:Int = 0;
    if (onlyEvents)
    {
      pruneEventNotes(state.curRenderedNotes);
      if (andNext)
        pruneEventNotes(state.nextRenderedNotes);
    } else
    {
      // Destroy any rendered event notes before clearing the current section's note group in O(N).
      final curMembers:Array<Note> = state.curRenderedNotes.members;
      for (idx in 0...curMembers.length)
      {
        final existing:Note = curMembers[idx];
        if (existing != null && existing.noteData == -1)
          existing.destroy();
      }
      state.curRenderedNotes.clear();
      destroyAndClearGroup(state.curRenderedNoteType);
      if (andNext)
      {
        destroyAndClearGroup(state.nextRenderedNotes);
        state.nextRenderedSustains.clear();
      }

      if (state._song.notes[curSec] != null)
      {
        final curSection:SwagSection = state._song.notes[curSec];
        totalGridNotes += curSection.sectionNotes.length;
        var currentStepCrochet:Float = ChartingTiming.stepCrochetAtSectionWithPrefix(prefix, bpmMap, songBpm, curSec);
        if (currentStepCrochet > 0) Conductor.changeBPM(15000 / currentStepCrochet);

        // CURRENT SECTION
        for (i in curSection.sectionNotes)
        {
          if (noteCap > 0 && shownGridNotes >= noteCap) break;
          var note:Note = buildGridNote(state, i, false, curBeats, curStart, curDuration, curTop);
          state.curRenderedNotes.add(note);
          shownGridNotes++;
          if (note.sustainLength > 0)
          {
            state.curRenderedSustains.add(buildSusSprite(state, note, currentStepCrochet));
          }

          if (i[3] != null && note.noteType != null && note.noteType.length > 0)
          {
            var typeInt:Null<Int> = state.noteTypeMap.get(i[3]);
            var theType:String = '' + typeInt;
            if (typeInt == null) theType = '?';

            var daText:AttachedFlxText = new AttachedFlxText(0, 0, 100, theType, 24);
            daText.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
            daText.xAdd = -32;
            daText.yAdd = 6;
            daText.borderSize = 1;
            state.curRenderedNoteType.add(daText);
            daText.sprTracker = note;
          }
          note.mustPress = curSection.mustHitSection;
          if (i[1] > 3) note.mustPress = !note.mustPress;
        }
      }
    }

    // CURRENT EVENTS
    var startThing:Float = curStart;
    var endThing:Float = nextStart;
    for (i in state._song.events)
    {
      if (endThing > i[0] && i[0] >= startThing)
      {
        var note:Note = buildGridNote(state, i, false, curBeats, curStart, curDuration, curTop);
        state.curRenderedNotes.add(note);

        var text:String = 'Event: ' + note.eventName + ' (' + Math.floor(note.strumTime) + ' ms)' + '\nValue 1: ' + note.eventVal1 + '\nValue 2: '
          + note.eventVal2;
        if (note.eventLength > 1) text = note.eventLength + ' Events:\n' + note.eventName;

        var daText:AttachedFlxText = new AttachedFlxText(0, 0, 400, text, 12);
        daText.setFormat(Paths.font("vcr.ttf"), 12, FlxColor.WHITE, RIGHT, FlxTextBorderStyle.OUTLINE_FAST, FlxColor.BLACK);
        daText.xAdd = -410;
        daText.borderSize = 1;
        if (note.eventLength > 1) daText.yAdd += 8;
        state.curRenderedEventText.add(daText);
        daText.sprTracker = note;
      }
    }

    if (andNext)
    {
      final afterNextStart:Float = ChartingTiming.sectionStartTimeWithPrefix(prefix, bpmMap, songBpm, curSec + 2);
      final hasValidNext:Bool = curSec + 1 >= 0 && curSec + 1 < state._song.notes.length;
      final nextDuration:Float = hasValidNext ? afterNextStart - nextStart : 0;
      final nextBeats:Float = state.getSectionBeats(curSec + 1);
      final nextTop:Float = state.gridBG.y + state.gridBG.height;

      if (!onlyEvents && curSec < state._song.notes.length - 1)
      {
        final nextSection:SwagSection = state._song.notes[curSec + 1];
        final nextStepCrochet:Float = ChartingTiming.stepCrochetAtSectionWithPrefix(prefix, bpmMap, songBpm, curSec + 1);
        totalGridNotes += nextSection.sectionNotes.length;
        for (i in nextSection.sectionNotes)
        {
          if (noteCap > 0 && shownGridNotes >= noteCap) break;
          var note:Note = buildGridNote(state, i, true, nextBeats, nextStart, nextDuration, nextTop);
          note.alpha = 0.6;
          state.nextRenderedNotes.add(note);
          shownGridNotes++;
          if (note.sustainLength > 0)
          {
            state.nextRenderedSustains.add(buildSusSprite(state, note, nextStepCrochet));
          }
        }
      }

      // NEXT EVENTS
      for (i in state._song.events)
      {
        if (afterNextStart > i[0] && i[0] >= nextStart)
        {
          var note:Note = buildGridNote(state, i, true, nextBeats, nextStart, nextDuration, nextTop);
          note.alpha = 0.6;
          state.nextRenderedNotes.add(note);
        }
      }
    }
    if (!onlyEvents)
    {
      state.editorShownNotes = shownGridNotes;
      state.editorTotalGridNotes = totalGridNotes;
      state.editorNotesCapped = (noteCap > 0 && totalGridNotes > noteCap);
    }
    #if DISCORD_ALLOWED
    // Updating Discord Rich Presence (for updating Note Count)
    DiscordClient.changePresence("Chart Editor - Charting " + StringTools.replace(state._song.song, '-', ' '),
      '${FlxStringUtil.formatMoney(CoolUtil.getNoteAmount(state._song), false)} Notes');
    #end
  }

  public static function updateNoteUI(state:ChartingState):Void
  {
    if (state.curSelectedNote != null)
    {
      if (state.curSelectedNote[2] != null)
      {
        state.stepperSusLength.value = state.curSelectedNote[2];
        if (state.curSelectedNote[3] != null)
        {
          state.currentType = state.noteTypeMap.get(state.curSelectedNote[3]);
          if (state.currentType <= 0)
          {
            state.noteTypeDropDown.selectedLabel = '';
          } else
          {
            state.noteTypeDropDown.selectedLabel = state.currentType + '. ' + state.curSelectedNote[3];
          }
        }
      } else
      {
        state.eventDropDown.selectedLabel = state.curSelectedNote[1][state.curEventSelected][0];
        var selected:Int = Std.parseInt(state.eventDropDown.selectedId);
        if (selected > 0 && selected < state.eventStuff.length)
        {
          state.descText.text = state.eventStuff[selected][1];
        }
        state.value1InputText.text = state.curSelectedNote[1][state.curEventSelected][1];
        state.value2InputText.text = state.curSelectedNote[1][state.curEventSelected][2];
      }
      state.strumTimeInputText.text = '' + state.curSelectedNote[0];
    }
  }
}
