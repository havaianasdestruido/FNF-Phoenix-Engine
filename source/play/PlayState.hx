package play;

import shaders.ErrorHandledShader.ErrorHandledRuntimeShader;

import backend.ClientPrefs;
import backend.ScreenLayout;
import backend.Conductor;
import play.helpers.PlayStateLayout;
import play.helpers.PlayStateModchart;
import backend.Conductor.Rating;
import backend.CoolUtil;
import backend.DiscordClient;
import backend.Highscore;
import backend.LuaDiagnostics;
import backend.MenuMusic;
import backend.LuaDiagnostics.LuaDiagLevel;
#if MODS_ALLOWED
#end
import backend.MusicBeatState;
import backend.PlayerStats;
import backend.WeekData;

import data.Section.SwagSection;
import data.Song;
import data.StageData;

import debug.PoolStats;
import debug.RamGraph;

import editors.CharacterEditorState;
import editors.ChartingState;

import flixel.addons.effects.FlxTrail;
import flixel.input.keyboard.FlxKey;
import flixel.ui.FlxBar;
import flixel.util.FlxSort;

import objects.*;

import openfl.events.KeyboardEvent;
import openfl.system.System;

import play.BaseStage;
import play.BaseStage.Countdown;
import play.CutsceneHandler;
// The decomposed gameplay helpers live in `play.helpers`. Haxe only resolves
// unqualified types from the current package (`play`), so every helper this file
// delegates to has to be imported explicitly. (#88: found while adding
// PlayStateNoteHelpers.sortNoteGroup calls to update())
import play.helpers.HitTiming;
import play.helpers.PlayStateCamera;
import play.helpers.PlayStateCharacters;
import play.helpers.PlayStateChartLoader;
import play.helpers.PlayStateCountdown;
import play.helpers.PlayStateCutscenes;
import play.helpers.PlayStateDistantNotes;
import play.helpers.PlayStateEvents;
import play.helpers.PlayStateExtraVocals;
import play.helpers.PlayStateHaptics;
import play.helpers.PlayStateInput;
import play.helpers.PlayStateMetronome;
import play.helpers.PlayStateNoteHelpers;
import play.helpers.PlayStateNotes;
import play.helpers.PlayStatePlayback;
import play.helpers.PlayStateRating;
import play.helpers.PlayStateRender;
import play.helpers.PlayStateScripts;
import play.helpers.PlayStateShaders;
import play.helpers.PlayStateStageDim;
import play.helpers.PlayStateStageObjects;
import play.helpers.PlayStateLaneUnderlay;
import play.helpers.PlayStateResume;
import play.helpers.PlayStateAndroidMedia;
import play.helpers.SongStagePolicy;
import play.helpers.PlayStateAccessibility;
import play.helpers.PlayStateAdaptivePerformance;
#if HSCRIPT_ALLOWED
import psychlua.HScript;
import psychlua.DebugLuaText;
#end
#if android
import android.platform.AndroidHardwareInput;
import play.helpers.PlayStateHardwareInput;
#end
import play.helpers.ResumeCountdownMath;
import play.objects.*;

import headers.Play;

import shaders.CrossFade;
import shaders.PulseEffectAlt;

import states.FreeplayState;
import states.LoadingState;
import states.MainMenuState;
import states.RenderingDoneSubState;
import states.StoryMenuState;
import states.substates.GameOverSubstate;
import states.substates.PauseSubState;

import backend.Controls;
import backend.RenderPaths;
import backend.Screenshot;
import objects.Alphabet;
import objects.AttachedSprite;
import objects.Character;
import objects.DialogueBoxPsych;
import objects.HealthIcon;
import objects.Note;
import objects.NoteSplash;
import objects.StrumNote;
import objects.VideoSprite;

#if SHADERS_ALLOWED
#end

class PlayState extends MusicBeatState
{
	private var singAnimations:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];

	public static var instance:PlayState;
	public static var STRUM_X = 48;
	public static var STRUM_X_MIDDLESCROLL = -278;

	public var renderPath(default, null):String = ClientPrefs.renderPath;

	public static var middleScroll:Bool = false;

	public static var ratingStuff:Array<Dynamic> = [];

	private var tauntKey:Array<FlxKey>;

	var lastUpdateTime:Float = 0.0;

	//event variables
	private var isCameraOnForcedPos:Bool = false;

	public var boyfriendMap:Map<String, Boyfriend> = new Map();
	public var dadMap:Map<String, Character> = new Map();
	public var gfMap:Map<String, Character> = new Map();
	public var modchartTweens:Map<String, FlxTween> = new Map<String, FlxTween>();
	#if (LUA_ALLOWED || PYTHON_ALLOWED)
	public var modchartSprites:Map<String, ModchartSprite> = new Map<String, ModchartSprite>();
	#else
	public var modchartSprites:Map<String, Dynamic> = new Map<String, Dynamic>();
	#end
	public var modchartTimers:Map<String, FlxTimer> = new Map<String, FlxTimer>();
	public var modchartSounds:Map<String, FlxSound> = new Map<String, FlxSound>();
	public var modchartTexts:Map<String, FlxText> = new Map<String, FlxText>();
	public var modchartSaves:Map<String, FlxSave> = new Map<String, FlxSave>();
	/** FunkinModchart-style runtime (see `play.helpers.PlayStateModchart`). */
	public var modchart:modchart.ModchartManager = null;

	public var hitSoundString:String = ClientPrefs.hitsoundType;

	public var BF_X:Float = 770;
	public var BF_Y:Float = 100;
	public var DAD_X:Float = 100;
	public var DAD_Y:Float = 100;
	public var GF_X:Float = 400;
	public var GF_Y:Float = 130;

	public var songSpeedTween:FlxTween;
	public var songSpeed(default, set):Float = 1;
	public var songSpeedType:String = "multiplicative";

	public var noteKillOffset:Float = 350;

	public var playbackRate(default, set):Float = 1;

	public var npsSpeedMult:Float = 1;

	public var frameCaptured:Int = 0;

	public var boyfriendGroup:FlxSpriteGroup;
	public var dadGroup:FlxSpriteGroup;
	public var gfGroup:FlxSpriteGroup;
	public var grpCrossFade:FlxTypedGroup<CrossFade>;
	public var grpGFCrossFade:FlxTypedGroup<CrossFade>;
	public var grpBFCrossFade:FlxTypedGroup<CrossFade>;
	public var shaderUpdates:Array<Float->Void> = [];
	var botplayUsed:Bool = false;
	public static var curStage:String = '';
	public static var stageUI:String = "normal";
	public static var isPixelStage:Bool = false;

	@:noCompletion
	static function get_isPixelStage():Bool
		return stageUI == "pixel" || stageUI.endsWith("-pixel");

	public static var SONG:SwagSong = null;
	public static var isStoryMode:Bool = false;
	public static var wasOriginallyFreeplay:Bool = false;
	public static var storyWeek:Int = 0;
	public static var storyPlaylist:Array<String> = [];
	public static var storyDifficulty:Int = 1;

	var curTime:Float = 0;
	var songCalc:Float = 0;

	public var healthDrainAmount:Float = 0.023;
	public var healthDrainFloor:Float = 0.1;

	var strumsHit:Array<Bool> = [false, false, false, false, false, false, false, false];
	public var splashesPerFrame:Array<Int> = [0, 0, 0, 0];

	public var inst:FlxSound;
	public var vocals:FlxSound;
	public var opponentVocals:FlxSound;
	/**
	 * Chart-declared extra vocal stems ("unlimited vocals per strumline"),
	 * loaded by `PlayStateChartLoader.generateSong` from the chart's
	 * `extraVocals` array. Empty for charts without extra stems or when the
	 * Extra Vocal Stems option is off. See docs/EXTRA_VOCALS.md.
	 */
	public var extraVocals:Array<ExtraVocalTrack> = [];
	// Flixel music is persistent across states; remember which Sound belongs
	// to this song so the experimental tier can release it without stopping
	// replacement menu music that was started before the transition.
	var songMusicSound:openfl.media.Sound;
	// Some choices take effect only when the song is constructed. Remember
	// them if a script changes the profile before this state is destroyed.
	var experimentalMemorySession:Bool = false;
	public var metadataOnlyCharacters(default, null):Bool = false;
	// Character groups and stage visuals are chosen once per song. Runtime
	// profile changes take effect on restart instead of animating destroyed
	// groups or stopping events for still-visible characters.
	public var songCharacterVisuals(default, null):Bool = false;
	var intro3:FlxSound;
	var intro2:FlxSound;
	var intro1:FlxSound;
	var introGo:FlxSound;
	public var dad:Character = null;
	public var gf:Character = null;
	public var boyfriend:Boyfriend = null;
	public var bfNoteskin:String = null;
	public var dadNoteskin:String = null;

	public static var iconOffset:Int = 26;

	var tankmanAscend:Bool = false; // funni (2021 nostalgia oh my god)

	public var notes:FlxTypedGroup<Note>;
	public var sustainNotes:FlxTypedGroup<Note>;
	public var killNotes:Array<Note> = [];
	public var unspawnNotes:Array<PreloadedChartNote> = [];
	public var eventNotes:Array<EventNote> = [];

	//Handles the new epic mega sexy cam code that i've done
	public var camFollow:FlxPoint;
	public var camFollowPos:FlxObject;
	private static var prevCamFollow:FlxPoint;
	private static var prevCamFollowPos:FlxObject;

	public var strumLineNotes:FlxTypedGroup<StrumNote>;
	public var opponentStrums:FlxTypedGroup<StrumNote>;
	public var playerStrums:FlxTypedGroup<StrumNote>;
	public var grpHoldSplashes:FlxTypedGroup<SustainSplash>;
	public var grpNoteSplashes:FlxTypedGroup<NoteSplash>;

	/** These overrides belong to this PlayState only; ClientPrefs is never changed. */
	public var adaptivePerformance(default, null):PlayStateAdaptivePerformance = null;
	public var adaptiveSplashesDisabled(get, never):Bool;
	public var adaptiveRatingsDisabled(get, never):Bool;
	public var adaptiveCameraZoomsDisabled(get, never):Bool;

	inline function get_adaptiveSplashesDisabled():Bool
		return adaptivePerformance != null && adaptivePerformance.policy.splashesDisabled;
	inline function get_adaptiveRatingsDisabled():Bool
		return adaptivePerformance != null && adaptivePerformance.policy.ratingsDisabled;
	inline function get_adaptiveCameraZoomsDisabled():Bool
		return adaptivePerformance != null && adaptivePerformance.policy.cameraZoomsDisabled;

	public var camZooming:Bool = false;
	public var camZoomingMult:Float = 1;
	public var camZoomingDecay:Float = 2.5;
	private var curSong:String = "";

	public var gfSpeed:Int = 1;
	public var health:Float;
	private var displayedHealth:Float;
	public var maxHealth:Float = 2;

	public var botEnergy:Float = 1;

	public var totalNotesPlayed:Float = 0;
	public var combo:Float = 0;
	public var maxCombo:Float = 0;
	public var missCombo:Int = 0;
	/** Display-only Doido miss streak; does not change score or accuracy. */
	public var missCounter:MissCounter = new MissCounter();

	var notesAddedCount:Int = 0;
	var eventIndex:Int = 0;
	var notesToRemoveCount:Int = 0;
	var oppNotesToRemoveCount:Int = 0;

	var endingTimeLimit:Int = 20;

	//current zoom factor for camGame. Affects how much camGame is zoomed by, so tweening can actually be used.
	var camBopFactor:Float = 0;
	var camBopInterval:Float = 4;
	var camBopIntensity:Float = 1;

	var twistModifier:Float = 1;
	var twistAmount:Float = 1;
	var camTwistIntensity:Float = 0;
	var camTwistIntensity2:Float = 3;
	var camTwist:Bool = false;

	private var healthBarBG:AttachedSprite; //The image used for the health bar.
	public var healthBar:FlxBar;
	var songPercent:Float = 0;

	private var timeBarBG:AttachedSprite;
	public var timeBar:FlxBar;

	private var energyBarBG:AttachedSprite;
	public var energyBar:FlxBar;
	public var energyTxt:FlxText;

	public var ratingsData:Array<Rating> = Rating.loadDefault();
	public var perfects:Int = 0;
	public var sicks:Int = 0;
	public var goods:Int = 0;
	public var bads:Int = 0;
	public var poorRatings:Int = 0;
	/** Compatibility alias for the legacy Psych/JS Engine `shits` judgement counter. */
	public var shits(get, set):Int;
	inline function get_shits():Int return poorRatings;
	inline function set_shits(value:Int):Int {
		poorRatings = value;
		return value;
	}
	public var nps:Float = 0;
	public var maxNPS:Float = 0;
	public var oppNPS:Float = 0;
	public var maxOppNPS:Float = 0;
	public var enemyHits:Float = 0;
	public var opponentNoteTotal:Float = 0;
	public var polyphonyOppo:Float = 1;
	public var polyphonyBF:Float = 1;

	var pixelRatingPrefix:String = "";
	var pixelRatingSuffix:String = '';

	private var lerpingScore:Bool = false;

	private var generatedMusic:Bool = false;
	public var endingSong:Bool = false;
	public var startingSong:Bool = false;
	private var updateTime:Bool = true;
	public static var changedDifficulty:Bool = false;
	public static var chartingMode:Bool = false;
	public static var playerIsCheating:Bool = false; //Whether the player is cheating. Enables if you change BOTPLAY or Practice Mode in the Pause menu
	private var statsSongMod:String = '';
	private var statsRecorded:Bool = false;

	public static var disableBotWatermark:Bool = false;

	public var shownScore:Float = 0;

	public var fcStrings:Array<String> = ['No Play', 'PFC', 'SFC', 'GFC', 'BFC', 'FC', 'SDCB', 'Clear', 'TDCB', 'QDCB'];
	public var hitStrings:Array<String> = ['Perfect!!!', 'Sick!!', 'Good!', 'Bad.', 'Poor.', 'Miss..'];

	var charChangeTimes:Array<Float> = [];
	var charChangeNames:Array<String> = [];
	var charChangeTypes:Array<Int> = [];

	var multiChangeEvents:Array<Array<Float>> = [[], []];

	//Gameplay settings
	public var healthGain:Float = 1;
	public var healthLoss:Float = 1;
	public var hpDrainLevel:Float = 1;
	public var instakillOnMiss:Bool = false;
	public var sickOnly:Bool = false;
	public var cpuControlled(default, set):Bool = false;
	inline function set_cpuControlled(value:Bool){
		cpuControlled = value;
		if (botplayTxt != null) // this assures it'll always show up
			botplayTxt.visible = (!ClientPrefs.hideHud && ClientPrefs.botTxtStyle != 'Hide') ? cpuControlled : false;

		return cpuControlled;
	}
	public var practiceMode:Bool = false;
	public var opponentDrain:Bool = false;
	public static var opponentChart:Bool = false;
	public static var bothSides:Bool = false;
	var randomMode:Bool = false;
	var flip:Bool = false;
	var stairs:Bool = false;
	var waves:Bool = false;
	var oneK:Bool = false;
	var randomSpeedThing:Bool = false;
	public var trollingMode:Bool = false;
	public var jackingtime:Float = 0;
	public var minSpeed:Float = 0.1;
	public var maxSpeed:Float = 10;

	public var botplaySine:Float = 0;
	public var botplayTxt:FlxText;
	public var renderedTxt:FlxText;
	/** Optional fixed-screen RAM history shown during gameplay. */
	public var ramGraph:RamGraph;

	public var iconP1:HealthIcon;
	public var iconP2:HealthIcon;
	public var camHUD:FlxCamera;
	// Created only for the opt-in distant-note effect; see PlayStateDistantNotes.
	public var camNotes:FlxCamera;
	public var distantNoteShader:shaders.DistantNoteShader;
	public var camGame:FlxCamera;
	public var camOther:FlxCamera;
	/**
	 * Screen-fixed black quad implementing `ClientPrefs.stageDim`
	 * (Options -> Visuals and UI). Drawn on `camGame` only, above the stage and
	 * the characters and below the note camera/HUD; see
	 * `play.helpers.PlayStateStageDim`.
	 */
	public var stageDimOverlay:FlxSprite;
	/**
	 * Dark strip behind the player's lanes implementing `ClientPrefs.laneUnderlayAlpha`
	 * (Options -> Visuals and UI). One stretched 1x1 black quad drawn on the
	 * notes camera, above the stage and below the notes/strums; see
	 * `play.helpers.PlayStateLaneUnderlay`.
	 */
	public var laneUnderlayOverlay:FlxSprite;
	private var layoutWidth:Int = 0;
	public var cameraSpeed:Float = 1;
	var hitsoundImage:FlxSprite;
	var hitsoundImageToLoad:String;

	//ok moxie this doesn't cause memory leaks
	public var scoreTxtUpdateFrame:Int = 0;
	public var popUpsFrame:Int = 0;
	public var missRecalcsPerFrame:Int = 0;
	public var hitImagesFrame:Int = 0;

	var notesHitArray:Array<Float> = [];
	var oppNotesHitArray:Array<Float> = [];
	var notesHitDateArray:Array<Float> = [];
	var oppNotesHitDateArray:Array<Float> = [];

	var dialogue:Array<String> = ['blah blah blah', 'coolswag'];
	var dialogueJson:DialogueFile = null;

	var EngineWatermark:FlxText;

	/** Platform badge drawn on top of the watermark; null when turned off. */
	public var platformIcon:PlatformIcon;

	public static var screenshader:PulseEffectAlt;

	var disableTheTripper:Bool = false;
	var disableTheTripperAt:Int;

	var heyTimer:Float;

	public var singDurMult:Int = 1;

	// Timing popup
	public var msTxt:MSText;
	public var msTimer:FlxTimer = null;
	public var restartTimer:FlxTimer = null;

	/**
	 * `true` while the unpause 3-2-1-GO countdown (`ClientPrefs.resumeCountdown`) is running.
	 * `false` the rest of the time. Published to scripts via `setOnScripts('resumeCountdownActive', ...)`.
	 */
	public var resumeCountdownActive:Bool = false;
	public var resumeTimer:FlxTimer = null;
	/**
	 * Marked by `states.substates.PauseSubState` at the unpause call sites (Resume row,
	 * unpause BACK binding) so `closeSubState()` can tell an intentional unpause apart
	 * from other pause-substate closes (End Song, Skip Time forward, charting) and
	 * start the countdown only for the former. Consumed (and cleared) by `closeSubState()`.
	 */
	public var resumeCountdownWanted:Bool = false;

	// Timing popup for simplified ratings
	public var judgeTxt:JudgeText;
	public var judgeTxtTimer:FlxTimer = null;

	public var oppScore:Float = 0;
	public var songScore:Float = 0;
	public var songHits:Int = 0;
	public var songMisses:Float = 0;
	public var scoreTxt:FlxText;
	var timeTxt:FlxText;

	var scoreTxtTween:FlxTween;

	public static var campaignScore:Float = 0;
	public static var campaignMisses:Int = 0;
	/** Accumulated judged results for the currently playing story week. */
	public static var campaignResults:Null<states.ResultsData> = null;

	/** Signed hit offsets in milliseconds; positive values are early, negative late. */
	public var hitOffsets:Array<Float> = [];
	public static var seenCutscene:Bool = false;
	public static var deathCounter:Int = 0;

	public static var shouldDrainHealth:Bool = false;

	//Private value for defaultCamZoom. This is so tweening can be used without calling a 'set' function every frame.
	private var _defaultCamZoom:Float = 1.05;

	public var defaultCamZoom(get, set):Float;

	public var ogCamZoom:Float = 1.05;

	// how big to stretch the pixel art assets
	public static var daPixelZoom:Float = 6;

	public static var sectionsLoaded:Int = 0;
	public var notesLoadedRN:Int = 0;

	public var inCutscene:Bool = false;
	public var skipCountdown:Bool = false;
	var songLength:Float = 0;

	public var boyfriendCameraOffset:Array<Float> = null;
	public var opponentCameraOffset:Array<Float> = null;
	public var girlfriendCameraOffset:Array<Float> = null;

	var heyStopTrying:Bool = false;

	#if DISCORD_ALLOWED
	// Discord RPC variables
	var storyDifficultyText:String = "";
	var detailsText:String = "";
	var detailsPausedText:String = "";
	#end

	// Achievement tracking
	var keysPressed:Array<Bool> = [];
	var boyfriendIdleTime:Float = 0.0;
	var boyfriendIdled:Bool = false;

	// Lua integration
	#if LUA_ALLOWED
	public var luaArray:Array<FunkinLua> = [];
	private var luaDebugGroup:FlxTypedGroup<DebugLuaText>;
	#end

	// Python integration
	#if PYTHON_ALLOWED
	public var pythonArray:Array<PythonScript> = [];
	private var pythonDebugGroup:FlxTypedGroup<DebugLuaText>;
	#end
	// HScript integration (standalone .hx/.hscript mods, no Lua parent required)
	#if HSCRIPT_ALLOWED
	public var hscriptArray:Array<HScript> = [];
	private var hscriptDebugGroup:FlxTypedGroup<DebugLuaText>;
	#end
	public var introSoundsSuffix:String = '';

	// Debug buttons
	private var debugKeysChart:Array<FlxKey>;
	private var debugKeysCharacter:Array<FlxKey>;

	// Less laggy controls
	private var keysArray:Array<Dynamic>;
	private var controlArray:Array<String>;

	public var songName:String;

	var formattedScore:String;
	var formattedSongMisses:String;
	var formattedCombo:String;
	var formattedMaxCombo:String;
	var formattedNPS:String;
	var formattedMaxNPS:String;
	var formattedOppNPS:String;
	var formattedMaxOppNPS:String;
	var npsString:String;
	var accuracy:String;
	var fcString:String;
	var hitsound:FlxSound;

	var botText:String;
	var tempScore:String;

	var startingTime:Float = haxe.Timer.stamp();
	var endingTime:Float = haxe.Timer.stamp();

	// FFMpeg values :)
	var ffmpegMode = ClientPrefs.ffmpegMode;
	var targetFPS = ClientPrefs.targetFPS;
	var unlockFPS = ClientPrefs.unlockFPS;
	var renderGCRate = ClientPrefs.renderGCRate;
	static var capture:Screenshot = new Screenshot();

	// Callbacks for stages
	public var startCallback:Void->Void = null;
	public var endCallback:Void->Void = null;

	override public function onResize(width:Int, height:Int):Void
	{
		super.onResize(width, height);
		if (layoutWidth != 0) PlayStateLayout.resize(this, layoutWidth);
		layoutWidth = FlxG.width;
		if (ramGraph != null) ramGraph.x = ScreenLayout.contentLeft(FlxG.width) + 8;
		if (adaptivePerformance != null) adaptivePerformance.repositionNotice();
	}

	override public function draw()
	{
		// Runs after FlxG.cameras.update(), so HUD shake is included.
		PlayStateDistantNotes.syncDistantNotes(this);
		super.draw();
	}

	/** Pending controller disconnect handled on the gameplay update. */
	var controllerDisconnectPending:Bool = false;

	/** Queue a disconnect for the next gameplay update. */
	function onControllerDisconnected(device:Dynamic):Void
	{
		if (ClientPrefs.pauseOnControllerDisconnect && startedCountdown && !paused)
			controllerDisconnectPending = true;
	}

	override public function create()
	{
		#if android
		android.platform.AndroidGamepad.onDisconnected.add(onControllerDisconnected);
		#else
		FlxG.gamepads.deviceDisconnected.add(onControllerDisconnected);
		#end
		experimentalMemorySession = backend.LowMemory.policy().skipSongPreload;
		songCharacterVisuals = ClientPrefs.charsAndBG;
		metadataOnlyCharacters = backend.LowMemory.experimentalHudOnly();
		// #88: per-play pool accounting so the debug overlay reports this song's numbers.
		PoolStats.reset();

		// [P3] Shader warm-up: every shader created from here on (stage filters,
		// runtime shaders from scripts) is compiled before the countdown starts.
		PlayStateShaders.beginLoad();

		layoutWidth = FlxG.width;
		FlxG.mouse.visible = false;
		//Stops playing on a height that isn't divisible by 2
		if (ClientPrefs.ffmpegMode && ClientPrefs.resolution != null) {
			// AIR does not support the native window-resize path used by render mode.
			#if (desktop && !air)
			var resolutionValue = cast(ClientPrefs.resolution, String);

			if (resolutionValue != null) {
				var parts = resolutionValue.split('x');

				if (parts.length == 2) {
					var width = Std.parseInt(parts[0]);
					var height = Std.parseInt(parts[1]);

					if (width != null && height != null) {
						CoolUtil.resetResScale(width, height);
						FlxG.resizeWindow(width, height); // also updates cameras and touch mapping
					}
				}
			}
			#end
		}
		if (ffmpegMode) {
			if (unlockFPS)
			{
				FlxG.updateFramerate = 1000;
				FlxG.drawFramerate = 1000;
			}
			FlxG.fixedTimestep = true;
			FlxG.animationTimeScale = ClientPrefs.framerate / targetFPS;
			// Both rendering modes go through initRender so the output folder is
			// created up front (Classic mode used to rely on the per-frame
			// screenshot save, which failed silently on Windows).
			if (renderPath == null || renderPath.length == 0) renderPath = RenderPaths.DEFAULT_RENDER_PATH;
			// Anchored once here so Classic mode's per-song folders land in the same
			// place as the MP4 (on Windows that is the game's own folder, not
			// whatever working directory the shortcut/launcher happened to use).
			renderPath = RenderPaths.resolveDirectory(renderPath, RenderPaths.baseDirectory());
			initRender(renderPath);
			FlxG.signals.preStateSwitch.addOnce(() -> stopRender());
		}

		if (noteLimit == 0) noteLimit = 2147483647;

		#if sys
		if (FileSystem.exists(Paths.getSharedPath('sounds/hitsounds/' + ClientPrefs.hitsoundType.toLowerCase() + '.txt')))
			hitsoundImageToLoad = File.getContent(Paths.getSharedPath('sounds/hitsounds/' + ClientPrefs.hitsoundType.toLowerCase() + '.txt'));
		#if MODS_ALLOWED
		else if (FileSystem.exists(Paths.modFolders('sounds/hitsounds/' + ClientPrefs.hitsoundType.toLowerCase() + '.txt')))
			hitsoundImageToLoad = File.getContent(Paths.modFolders('sounds/hitsounds/' + ClientPrefs.hitsoundType.toLowerCase() + '.txt'));
		#end
		#end

		#if cpp
		inline cpp.vm.Gc.enable(ClientPrefs.enableGC || ffmpegMode && !ClientPrefs.noRenderGC); //lagspike prevention
		#end
		inline Paths.clearStoredMemory();
		// With speculative preloading disabled there is nothing to preserve from
		// the loading screen. Release the previous state's caches *before* this
		// song allocates its textures and audio, reducing the transition peak.
		if (backend.LowMemory.policy().skipSongPreload) Paths.clearUnusedMemory();

		#if sys
		debug.FrameProfiler.beginGC(true);
		System.gc();
		debug.FrameProfiler.endGC();
		#end

		// for lua
		instance = this;

		screenshader = new PulseEffectAlt();

		debugKeysChart = ClientPrefs.copyKey(ClientPrefs.keyBinds.get('debug_1'));
		debugKeysCharacter = ClientPrefs.copyKey(ClientPrefs.keyBinds.get('debug_2'));
		PauseSubState.songName = null; //Reset to default
		playbackRate = ClientPrefs.getGameplaySetting('songspeed', 1);
		tauntKey = ClientPrefs.copyKey(ClientPrefs.keyBinds.get('taunt'));

		keysArray = [];

		controlArray = ['NOTE_LEFT', 'NOTE_DOWN', 'NOTE_UP', 'NOTE_RIGHT'];

		for (e in controlArray)
			keysArray.push(ClientPrefs.copyKey(ClientPrefs.keyBinds.get(e.toLowerCase())));

		// For the "Just the Two of Us" achievement
		for (i in 0...keysArray.length)
		{
			keysPressed.push(false);
		}

		screenshader.waveAmplitude = 1;
		screenshader.waveFrequency = 2;
		screenshader.waveSpeed = 1;
		screenshader.shader.time = new flixel.math.FlxRandom().float(-100000, 100000);

		// The loading screen already faded the menu theme out while the chart was
		// loading (Options -> Fade Menu Music); drop whatever is left of it before
		// the instrumental takes the music channel over.
		if (FlxG.sound.music != null)
			FlxG.sound.music.stop();
		MenuMusic.forget();

		// Gameplay settings
		healthGain = ClientPrefs.getGameplaySetting('healthgain', 1);
		healthLoss = ClientPrefs.getGameplaySetting('healthloss', 1);
		hpDrainLevel = ClientPrefs.getGameplaySetting('drainlevel', 1);
		instakillOnMiss = ClientPrefs.getGameplaySetting('instakill', false);
		sickOnly = ClientPrefs.getGameplaySetting('onlySicks', false);
		practiceMode = startOnTimePractice != null ? startOnTimePractice : ClientPrefs.getGameplaySetting('practice', false);
		cpuControlled = startOnTimeBotplay != null ? startOnTimeBotplay : ClientPrefs.getGameplaySetting('botplay', false);
		opponentChart = ClientPrefs.getGameplaySetting('opponentplay', false);
		bothSides = ClientPrefs.getGameplaySetting('bothsides', false);
		trollingMode = ClientPrefs.getGameplaySetting('thetrollingever', false);
		opponentDrain = ClientPrefs.getGameplaySetting('opponentdrain', false);
		randomMode = ClientPrefs.getGameplaySetting('randommode', false);
		flip = ClientPrefs.getGameplaySetting('flip', false);
		stairs = ClientPrefs.getGameplaySetting('stairmode', false);
		waves = ClientPrefs.getGameplaySetting('wavemode', false);
		oneK = ClientPrefs.getGameplaySetting('onekey', false);
		randomSpeedThing = ClientPrefs.getGameplaySetting('randomspeed', false);
		jackingtime = ClientPrefs.getGameplaySetting('jacks', 0);
		minSpeed = ClientPrefs.getGameplaySetting('randomspeedmin', 0.1);
		maxSpeed = ClientPrefs.getGameplaySetting('randomspeedmax', 10);

		middleScroll = ClientPrefs.middleScroll || bothSides || PlayStateDistantNotes.distantNotesEnabled();
		if (bothSides) opponentChart = false;

		if (ffmpegMode)
			cpuControlled = true;
		if (backend.Benchmark.active)
			cpuControlled = true; // the benchmark is always botplay; it is a measurement, not a challenge

		camGame = new FlxCamera();
		camHUD = new FlxCamera();
		camOther = new FlxCamera();
		camHUD.bgColor.alpha = camOther.bgColor.alpha = 0;

		FlxG.cameras.reset(camGame);
		FlxG.cameras.add(camHUD, false);
		PlayStateDistantNotes.setupDistantNotes(this);
		FlxG.cameras.add(camOther, false);
		grpHoldSplashes = new FlxTypedGroup<SustainSplash>((ClientPrefs.maxSplashLimit != 0 ? ClientPrefs.maxSplashLimit : 10000));
		grpNoteSplashes = new FlxTypedGroup<NoteSplash>((ClientPrefs.maxSplashLimit != 0 ? ClientPrefs.maxSplashLimit : 10000));

		FlxG.cameras.setDefaultDrawTarget(camGame, true);

		persistentUpdate = true;
		persistentDraw = true;
		if (SONG == null)
			SONG = Song.loadFromJson('test');

		Conductor.mapBPMChanges(SONG);
		Conductor.changeBPM(SONG.bpm);

		if (!chartingMode) CoolUtil.currentDifficulty = CoolUtil.difficultyString();

		#if DISCORD_ALLOWED
		storyDifficultyText = CoolUtil.difficulties[storyDifficulty];

		// String that contains the mode defined here so it isn't necessary to call changePresence for each mode
		if (isStoryMode)
			detailsText = "Story Mode: " + WeekData.getCurrentWeek().weekName;
		else
			detailsText = "Freeplay";

		// String for when the game is paused
		detailsPausedText = "BRB! - " + detailsText;
		#end

		GameOverSubstate.resetVariables();
		playerIsCheating = false;
		statsRecorded = false;
		statsSongMod = (Mods.currentModDirectory != null) ? Mods.currentModDirectory : '';
		songName = Paths.formatToSongPath(SONG.song);
		// Keep the chart's stage even while HUD-only mode skips its visuals, so
		// a later restart after leaving the profile can restore it. Experimental
		// mode still reads the small JSON for pixel notes and countdown sounds.
		final metadataOnly:Bool = metadataOnlyCharacters;
		final stageSelection = SongStagePolicy.select(SONG.stage, StageData.vanillaSongStage(Song.loadedSongName),
			songCharacterVisuals, metadataOnly);
		SONG.stage = stageSelection.chartStage;
		curStage = stageSelection.visualStage;
		var stageData:StageFile = StageData.getStageFile(stageSelection.metadataStage);

		stageUI = "normal";
		if (stageData.stageUI != null && stageData.stageUI.trim().length > 0)
			stageUI = stageData.stageUI;
		else if (stageData.isPixelStage)
			stageUI = "pixel";

		_defaultCamZoom = ogCamZoom = stageData.defaultZoom;
		isPixelStage = stageData.isPixelStage;
		BF_X = stageData.boyfriend[0];
		BF_Y = stageData.boyfriend[1];
		GF_X = stageData.girlfriend[0];
		GF_Y = stageData.girlfriend[1];
		DAD_X = stageData.opponent[0];
		DAD_Y = stageData.opponent[1];

		if(stageData.camera_speed != null)
			cameraSpeed = stageData.camera_speed;

		boyfriendCameraOffset = stageData.camera_boyfriend;
		if(boyfriendCameraOffset == null) //I should have done this from the start :rolling_eyes:
			boyfriendCameraOffset = [0, 0];

		opponentCameraOffset = stageData.camera_opponent;
		if(opponentCameraOffset == null)
			opponentCameraOffset = [0, 0];

		girlfriendCameraOffset = stageData.camera_girlfriend;
		if(girlfriendCameraOffset == null)
			girlfriendCameraOffset = [0, 0];

		boyfriendGroup = new FlxSpriteGroup(BF_X, BF_Y);
		dadGroup = new FlxSpriteGroup(DAD_X, DAD_Y);
		gfGroup = new FlxSpriteGroup(GF_X, GF_Y);

		startCallback = startCountdown;
		endCallback = endSong;

		switch (curStage)
		{
			case 'stage': new stages.StageWeek1(); //Week 1
			case 'spooky': new stages.Spooky(); //Week 2
			case 'philly': new stages.Philly(); //Week 3
			case 'limo': new stages.Limo(); //Week 4
			case 'mall': new stages.Mall(); //Week 5 - Cocoa, Eggnog
			case 'mallEvil': new stages.MallEvil(); //Week 5 - Winter Horrorland
			case 'school': new stages.School(); //Week 6 - Senpai, Roses
			case 'schoolEvil': new stages.SchoolEvil(); //Week 6 - Thorns
			case 'tank': new stages.Tank(); //Week 7 - Ugh, Guns, Stress
			case 'phillyStreets': new stages.PhillyStreets(); 	//Weekend 1 - Darnell, Lit Up, 2Hot
			case 'phillyBlazin': new stages.PhillyBlazin();	//Weekend 1 - Blazin
			case 'phillyStreetsBF': new stages.PhillyStreetsBF(); //Darnell (BF Mix)
		}

		if (Paths.formatToSongPath(SONG.song) == 'stress')
			GameOverSubstate.characterName = 'bf-holding-gf-dead';

		if (Note.globalRgbShaders.length > 0) Note.globalRgbShaders = [];
		Paths.initDefaultSkin(SONG.arrowSkin);
		// Pixel notes load their own sheets on demand; warming the regular
		// Sparrow atlas here only increases the experimental song's peak RAM.
		if (!isPixelStage || !experimentalMemorySession) Paths.initNote(SONG.arrowSkin);

		if(isPixelStage) {
			introSoundsSuffix = '-pixel';
		}

		if (ClientPrefs.crossFadeLimit != null)
			grpCrossFade = new FlxTypedGroup<CrossFade>(ClientPrefs.crossFadeLimit); // limit
		else
			grpCrossFade = new FlxTypedGroup<CrossFade>(4); // limit

		if (ClientPrefs.crossFadeLimit != null)
			grpGFCrossFade = new FlxTypedGroup<CrossFade>(ClientPrefs.crossFadeLimit); // limit
		else
			grpGFCrossFade = new FlxTypedGroup<CrossFade>(4); // limit

		if (ClientPrefs.boyfriendCrossFadeLimit != null)
			grpBFCrossFade = new FlxTypedGroup<CrossFade>(ClientPrefs.boyfriendCrossFadeLimit); // limit
		else
			grpBFCrossFade = new FlxTypedGroup<CrossFade>(1); // limit

		add(grpCrossFade);
		add(grpGFCrossFade);
		add(grpBFCrossFade);

		// JSON stage objects (Stage Editor) interleave with the character
		// groups. Vanilla stages have no `objects` array, so this is the
		// historical add-gf-then-dad-then-bf order. Needed for blammed lights.
		if (curStage != null && curStage.length > 0)
			PlayStateStageObjects.spawn(this, stageData);
		else
		{
			add(gfGroup);
			add(dadGroup);
			add(boyfriendGroup);
		}

		#if LUA_ALLOWED
		luaDebugGroup = new FlxTypedGroup<DebugLuaText>();
		luaDebugGroup.cameras = [camOther];
		add(luaDebugGroup);
		#end

		#if PYTHON_ALLOWED
		pythonDebugGroup = new FlxTypedGroup<DebugLuaText>();
		pythonDebugGroup.cameras = [camOther];
		add(pythonDebugGroup);
		#end

		#if HSCRIPT_ALLOWED
		hscriptDebugGroup = new FlxTypedGroup<DebugLuaText>();
		hscriptDebugGroup.cameras = [camOther];
		add(hscriptDebugGroup);
		#end

		// Lua pipeline diagnostics ([LuaDiag] lines, see backend.LuaDiagnostics):
		// this song's script load starts here and is summed up right before
		// onCreatePost.
		LuaDiagnostics.beginSession('"' + SONG.song + '"', LuaDiagnostics.verbose ? PlayStateScripts.luaDiagContext() : null, luaDiagOverlay);

		// "GLOBAL" SCRIPTS
		#if (LUA_ALLOWED || PYTHON_ALLOWED || (HSCRIPT_ALLOWED && sys))
		var filesPushed:Array<String> = [];
		#if HSCRIPT_ALLOWED
		var hscriptFilesPushed:Array<String> = [];
		#end
		var foldersToCheck:Array<String> = [Paths.getPreloadPath('scripts/')];

		#if MODS_ALLOWED
		foldersToCheck.insert(0, Paths.mods('scripts/'));
		if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			foldersToCheck.insert(0, Paths.mods(Mods.currentModDirectory + '/scripts/'));

		for(mod in Mods.getGlobalMods())
			foldersToCheck.insert(0, Paths.mods(mod + '/scripts/'));
		#end

		LuaDiagnostics.beginScan('global scripts', foldersToCheck);
		for (folder in foldersToCheck)
		{
			LuaDiagnostics.reviewFolder(folder, filesPushed);
			if(FileSystem.exists(folder))
			{
				var folderFiles:Array<String> = FileSystem.readDirectory(folder);
				#if HSCRIPT_ALLOWED
				// A .hx and a .hscript with the same base name are the same
				// script; prefer the .hx spelling inside one folder, and let
				// the first (highest-priority) folder win across folders.
				var hscriptChoices:Map<String, String> = [];
				for (file in folderFiles)
				{
					if(HScript.isHScriptFile(file))
					{
						var baseName:String = HScript.scriptBaseName(file);
						if(!hscriptChoices.exists(baseName) || file.toLowerCase().endsWith('.hx'))
							hscriptChoices.set(baseName, file);
					}
				}
				#end
				for (file in folderFiles)
				{
					#if LUA_ALLOWED
					if(file.endsWith('.lua') && !filesPushed.contains(file))
					{
						new FunkinLua(folder + file);
						filesPushed.push(file);
					}
					#end
					#if PYTHON_ALLOWED
					if(file.endsWith('.py') && !filesPushed.contains(file))
					{
						new PythonScript(folder + file);
						filesPushed.push(file);
					}
					#end
					#if HSCRIPT_ALLOWED
					if(HScript.isHScriptFile(file) && hscriptChoices.get(HScript.scriptBaseName(file)) == file
						&& !hscriptFilesPushed.contains(HScript.scriptBaseName(file)) && !filesPushed.contains(file))
					{
						HScript.fromFile(folder + file);
						hscriptFilesPushed.push(HScript.scriptBaseName(file));
						filesPushed.push(file);
					}
					#end
				}
			}
		}
		#end

		// STAGE SCRIPTS. A metadata-only stage must not start even an
		// accidentally named stages/.lua or stages/.hx script.
		if (curStage != null && curStage.length > 0)
		{
			#if (MODS_ALLOWED && LUA_ALLOWED)
			startLuasOnFolder('stages/' + curStage + '.lua');
			#elseif !LUA_ALLOWED
			PlayStateScripts.noteUnsupportedLua('stages/' + curStage + '.lua');
			#end
			#if (MODS_ALLOWED && PYTHON_ALLOWED)
			startPythonScriptOnFolder('stages/' + curStage + '.py');
			#end
			#if (MODS_ALLOWED && HSCRIPT_ALLOWED)
			startHScriptOnFolder('stages/' + curStage);
			#end
		}
		var gfVersion:String = SONG.gfVersion;

		if(gfVersion == null || gfVersion.length < 1)
		{
			switch (stageSelection.metadataStage)
			{
				case 'limo':
					gfVersion = 'gf-car';
				case 'mall' | 'mallEvil':
					gfVersion = 'gf-christmas';
				case 'school' | 'schoolEvil':
					gfVersion = 'gf-pixel';
				case 'tank':
					gfVersion = 'gf-tankmen';
				default:
					gfVersion = 'gf';
			}


			switch(Paths.formatToSongPath(SONG.song))
			{
				case 'stress':
					gfVersion = 'pico-speaker';
			}
			SONG.gfVersion = gfVersion; //Fix for the Chart Editor
		}
		health = startOnTimeHealth != null ? startOnTimeHealth : maxHealth / 2;
		displayedHealth = health;

		if (!stageData.hide_girlfriend && (songCharacterVisuals || metadataOnly))
		{
			// Keep an invisible stand-in for GF events and scripts too, without
			// loading her artwork or character script in experimental play.
			gf = new Character(0, 0, gfVersion, false, false, metadataOnly);
			if (!metadataOnly) startCharacterPos(gf);
			gfGroup.scrollFactor.set(0.95, 0.95);
			gfGroup.add(gf);
			if (metadataOnly) gfMap.set(gf.curCharacter, gf);
			else startCharacterLua(gf.curCharacter);
		}

		var ratingQuoteStuff:Array<Dynamic> = Mods.mergeAllTextsNamed('data/ratingQuotes/${ClientPrefs.rateNameStuff}.txt', '', true);
		if (ratingQuoteStuff == null || ratingQuoteStuff.indexOf(null) != -1){
			trace('Failed to find quotes for ratings!');
			// this should help fix a crash
			ratingQuoteStuff = [
				['How are you this bad?', 0.1],
				['You Suck!', 0.2],
				['Very Poor', 0.3],
				['Poor', 0.4],
				['Bad', 0.5],
				['Bruh', 0.6],
				['Meh', 0.69],
				['Nice', 0.7],
				['Good', 0.8],
				['Great', 0.9],
				['Sick!', 1],
				['Perfect!!', 1]
			];
			ratingStuff = ratingQuoteStuff.copy();
		}
		else
		{
			for (i in 0...ratingQuoteStuff.length)
			{
				var quotes:Array<Dynamic> = ratingQuoteStuff[i].split(',');
				if (quotes.length > 2) //In case your quote has more than 1 comma
				{
					var quotesToRemove:Int = 0;
					for (i in 1...quotes.length-1)
					{
						quotesToRemove++;
						quotes[0] += ',' + quotes[i];
					}
					if (quotesToRemove > 0)
						quotes.splice(1, quotesToRemove);

				}
				ratingStuff.push(quotes);
			}
		}

		if (!songCharacterVisuals)
		{
			// Experimental mode keeps the chart's vocal/noteskin/health data
			// without decoding either character atlas or running its scripts.
			// The pre-existing manual HUD-only option keeps its old behavior.
			dad = metadataOnly ? new Character(0, 0, SONG.player2 != null ? SONG.player2 : '', false, false, true)
				: new Character(0, 0, "");
			dadGroup.add(dad);

			boyfriend = metadataOnly ? new Boyfriend(0, 0, SONG.player1 != null ? SONG.player1 : '', true)
				: new Boyfriend(0, 0, "");
			boyfriendGroup.add(boyfriend);
			if (metadataOnly)
			{
				dadNoteskin = dad.noteskin;
				bfNoteskin = boyfriend.noteskin;
				// A later change back to the initial character can reuse its
				// stand-in rather than allocating a second one.
				dadMap.set(dad.curCharacter, dad);
				boyfriendMap.set(boyfriend.curCharacter, boyfriend);
			}
		} else {
			dad = new Character(0, 0, SONG.player2);
			startCharacterPos(dad, true);
			dadGroup.add(dad);
			startCharacterLua(dad.curCharacter);
			dadNoteskin = dad.noteskin;

			boyfriend = new Boyfriend(0, 0, SONG.player1);
			startCharacterPos(boyfriend);
			boyfriendGroup.add(boyfriend);
			startCharacterLua(boyfriend.curCharacter);
			bfNoteskin = boyfriend.noteskin;
		}

		shouldDrainHealth = (opponentDrain || (opponentChart ? boyfriend.healthDrain : dad.healthDrain));
		if (!opponentDrain && !Math.isNaN((opponentChart ? boyfriend : dad).drainAmount) && (opponentChart ? boyfriend : dad).drainFloor != 0) healthDrainAmount = opponentChart ? boyfriend.drainAmount : dad.drainAmount;
		if (!opponentDrain && !Math.isNaN((opponentChart ? boyfriend : dad).drainFloor) && (opponentChart ? boyfriend : dad).drainFloor != 0) healthDrainFloor = opponentChart ? boyfriend.drainFloor : dad.drainFloor;

		var camPos:FlxPoint = FlxPoint.get(girlfriendCameraOffset[0], girlfriendCameraOffset[1]);
		if(gf != null)
		{
			camPos.x += gf.getGraphicMidpoint().x + gf.cameraPosition[0];
			camPos.y += gf.getGraphicMidpoint().y + gf.cameraPosition[1];
		}

		if(dad.curCharacter.startsWith('gf')) {
			dad.setPosition(GF_X, GF_Y);
			if(gf != null)
				gf.visible = false;
		}

		var file:String = Paths.json(songName + '/dialogue'); //Checks for json/Psych Engine dialogue
		if (OpenFlAssets.exists(file)) {
			dialogueJson = DialogueBoxPsych.parseDialogue(file);
		}

		var file:String = Paths.txt(songName + '/' + songName + 'Dialogue'); //Checks for vanilla/Senpai dialogue
		if (OpenFlAssets.exists(file)) {
			dialogue = CoolUtil.coolTextFile(file);
		}

		Conductor.songPosition = -5000 / Conductor.songPosition;

		popUpGroup = new FlxTypedSpriteGroup<Popup>();
		add(popUpGroup);

		// Early/Late labels live in their own pool next to the ratings (Mic'd Up! port).
		timingGroup = new FlxTypedSpriteGroup<TimingPopup>();
		add(timingGroup);

		var showTime:Bool = (ClientPrefs.timeBarType != 'Disabled');

		timeTxt = new FlxText(STRUM_X + (FlxG.width / 2) - 248, 19, 400, "", 32);
		timeTxt.scrollFactor.set();
		timeTxt.alpha = 0;
		timeTxt.borderSize = 2;
		timeTxt.visible = showTime;
		if(ClientPrefs.downScroll) timeTxt.y = FlxG.height - 44;
		switch (ClientPrefs.timeBarStyle)
		{
			case 'Vanilla':
				timeTxt.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
				timeTxt.borderSize = 2;

			case 'Leather Engine':
				timeTxt.setFormat(Paths.font("vcr.ttf"), 18, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
				timeTxt.borderSize = 2;

			case 'JS Engine':
				timeTxt.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
				timeTxt.borderSize = 3;

			case 'TGT V4':
				timeTxt.setFormat(Paths.font("calibri.ttf"), 32, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
				timeTxt.borderSize = 2;

			case 'Kade Engine':
				timeTxt.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
				timeTxt.borderSize = 1;

			case 'Dave Engine':
				timeTxt.setFormat(Paths.font("comic.ttf"), 32, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
				timeTxt.borderSize = 2;

			case 'Doki Doki+':
				timeTxt.setFormat(Paths.font("Aller_rg.ttf"), 32, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
				timeTxt.borderSize = 2;

			case 'VS Impostor':
				timeTxt.x = STRUM_X + (FlxG.width / 2) - 585;
				timeTxt.setFormat(Paths.font("vcr.ttf"), 14, FlxColor.WHITE, LEFT, OUTLINE, FlxColor.BLACK);
				timeTxt.borderSize = 1;
		}


		if(ClientPrefs.timeBarType == 'Song Name')
		{
			timeTxt.text = SONG.song;
		}
		updateTime = showTime;

		timeBarBG = new AttachedSprite('timeBar');
		timeBarBG.x = timeTxt.x;
		timeBarBG.y = timeTxt.y + (timeTxt.height / 4);  // Adjust y position if needed for specific timeBarTypes
		timeBarBG.scrollFactor.set();
		timeBarBG.alpha = 0;
		timeBarBG.visible = showTime && !ClientPrefs.timeBarType.contains('(No Bar)');
		timeBarBG.xAdd = -4;
		timeBarBG.yAdd = -4;
		add(timeBarBG);

		timeBar = new FlxBar(timeBarBG.x + 4, timeBarBG.y + 4, LEFT_TO_RIGHT, Std.int(timeBarBG.width - 8), Std.int(timeBarBG.height - 8), this,
			'songPercent', 0, 1);
		timeBar.scrollFactor.set();
		timeBar.numDivisions = 800; // Adjust numDivisions if needed for performance
		timeBar.alpha = 0;
		timeBar.visible = showTime && !ClientPrefs.timeBarType.contains('(No Bar)');
		if (ClientPrefs.timeBarStyle != 'Dave Engine') add(timeBar);
		timeBarBG.sprTracker = timeBar;

		switch (ClientPrefs.timeBarStyle) {
			case 'VS Impostor':
				timeBarBG.loadGraphic(Paths.image('impostorTimeBar'));
				timeBar.createFilledBar(0xFF2e412e, 0xFF44d844);
				timeTxt.x += 10;
				timeTxt.y += 4;

			case 'Vanilla', 'TGT V4':
				timeBarBG.loadGraphic(Paths.image('timeBar'));
				timeBar.createFilledBar(FlxColor.BLACK, FlxColor.WHITE);
				timeBarBG.color = FlxColor.BLACK;

			case 'Leather Engine':
				if (timeBarBG != null && timeBar != null){
					timeBarBG.destroy();
					timeBar.destroy();
				}
				timeBarBG = new AttachedSprite('editorHealthBar');
				timeBarBG.x = timeTxt.x;
				timeBarBG.y = timeTxt.y + (timeTxt.height / 8);
				timeBarBG.scrollFactor.set();
				timeBarBG.alpha = 0;
				timeBarBG.visible = showTime && !ClientPrefs.timeBarType.contains('(No Bar)');
				timeBarBG.color = FlxColor.BLACK;
				timeBarBG.xAdd = -4;
				timeBarBG.yAdd = -4;
				timeBarBG.screenCenter(X);
				add(timeBarBG);

				timeBar = new FlxBar(timeBarBG.x + 4, timeBarBG.y + 4, LEFT_TO_RIGHT, Std.int(timeBarBG.width - 8), Std.int(timeBarBG.height - 8), this,
				'songPercent', 0, 1);
				timeBar.scrollFactor.set();
				timeBar.createFilledBar(FlxColor.BLACK, FlxColor.WHITE);
				timeBar.numDivisions = 400; //How much lag this causes?? Should i tone it down to idk, 400 or 200?
				timeBar.alpha = 0;
				timeBar.visible = showTime && !ClientPrefs.timeBarType.contains('(No Bar)');
				add(timeBar);
				timeBarBG.sprTracker = timeBar;

			case 'Kade Engine':
				if (timeBarBG != null && timeBar != null){
					timeBarBG.destroy();
					timeBar.destroy();
				}
				timeBarBG = new AttachedSprite('editorHealthBar');
				timeBarBG.x = timeTxt.x;
				timeBarBG.y = timeTxt.y + (timeTxt.height / 8);
				timeBarBG.scrollFactor.set();
				timeBarBG.alpha = 0;
				timeBarBG.visible = showTime && !ClientPrefs.timeBarType.contains('(No Bar)');
				timeBarBG.color = FlxColor.BLACK;
				timeBarBG.xAdd = -4;
				timeBarBG.yAdd = -4;
				timeBarBG.screenCenter(X);
				add(timeBarBG);

				timeBar = new FlxBar(timeBarBG.x + 4, timeBarBG.y + 4, LEFT_TO_RIGHT, Std.int(timeBarBG.width - 8), Std.int(timeBarBG.height - 8), this,
				'songPercent', 0, 1);
				timeBar.scrollFactor.set();
				timeBar.createFilledBar(FlxColor.GRAY, FlxColor.LIME);
				timeBar.numDivisions = 800; //How much lag this causes?? Should i tone it down to idk, 400 or 200?
				timeBar.alpha = 0;
				timeBar.visible = showTime && !ClientPrefs.timeBarType.contains('(No Bar)');
				add(timeBar);
				timeBarBG.sprTracker = timeBar;

			case 'Dave Engine':
				if (timeBarBG != null && timeBar != null){
					timeBarBG.destroy();
					timeBar.destroy();
				}
				timeBarBG = new AttachedSprite('DnBTimeBar');
				timeBarBG.screenCenter(X);
				timeBarBG.y = timeTxt.y + (timeTxt.height / 4);
				timeBarBG.antialiasing = true;
				timeBarBG.scrollFactor.set();
				timeBarBG.visible = showTime && !ClientPrefs.timeBarType.contains('(No Bar)');
				timeBarBG.xAdd = -4;
				timeBarBG.yAdd = -4;
				add(timeBarBG);

				timeBar = new FlxBar(timeBarBG.x + 4, timeBarBG.y + 4, LEFT_TO_RIGHT, Std.int(timeBarBG.width - 8), Std.int(timeBarBG.height - 8), this,
				'songPercent', 0, 1);
				timeBar.scrollFactor.set();
				timeBar.numDivisions = 800; //How much lag this causes?? Should i tone it down to idk, 400 or 200?
				timeBar.alpha = 0;
				timeBar.visible = showTime && !ClientPrefs.timeBarType.contains('(No Bar)');
				timeBarBG.sprTracker = timeBar;
				timeBar.createFilledBar(FlxColor.GRAY, FlxColor.fromRGB(dad.healthColorArray[0], dad.healthColorArray[1], dad.healthColorArray[2]));
				insert(members.indexOf(timeBarBG), timeBar);

			case 'Doki Doki+':
				timeBarBG.loadGraphic(Paths.image("dokiTimeBar"));
				timeBarBG.screenCenter(X);
				timeBar.createGradientBar([FlxColor.TRANSPARENT], [FlxColor.fromRGB(dad.healthColorArray[0], dad.healthColorArray[1], dad.healthColorArray[2]), FlxColor.fromRGB(boyfriend.healthColorArray[0], boyfriend.healthColorArray[1], boyfriend.healthColorArray[2])]);

			case 'JS Engine':
				if (timeBarBG != null && timeBar != null){
					timeBarBG.destroy();
					timeBar.destroy();
				}
				timeBarBG = new AttachedSprite('healthBar');
				timeBarBG.screenCenter(X);
				timeBarBG.x = timeTxt.x;
				timeBarBG.y = timeTxt.y + (timeTxt.height / 8);
				timeBarBG.scrollFactor.set();
				timeBarBG.alpha = 0;
				timeBarBG.visible = showTime && !ClientPrefs.timeBarType.contains('(No Bar)');
				timeBarBG.color = FlxColor.BLACK;
				timeBarBG.xAdd = -4;
				timeBarBG.yAdd = -4;
				timeBarBG.screenCenter(X);
				add(timeBarBG);

				timeBar = new FlxBar(timeBarBG.x + 4, timeBarBG.y + 4, LEFT_TO_RIGHT, Std.int(timeBarBG.width - 8), Std.int(timeBarBG.height - 8), this,
				'songPercent', 0, 1);
				timeBar.scrollFactor.set();
				timeBar.numDivisions = 1000; //How much lag this causes?? Should i tone it down to idk, 400 or 200?
				timeBar.alpha = 0;
				timeBar.visible = showTime && !ClientPrefs.timeBarType.contains('(No Bar)');
				timeBarBG.sprTracker = timeBar;
				timeBar.createGradientBar([FlxColor.TRANSPARENT], [FlxColor.fromRGB(boyfriend.healthColorArray[0], boyfriend.healthColorArray[1], boyfriend.healthColorArray[2]), FlxColor.fromRGB(dad.healthColorArray[0], dad.healthColorArray[1], dad.healthColorArray[2])]);
			add(timeBar);
		}
		add(timeTxt);

		timeBarBG.visible = showTime && !ClientPrefs.timeBarType.contains('(No Bar)');

		energyBarBG = new AttachedSprite('timeBar');
		energyBarBG.x = ScreenLayout.contentLeft(FlxG.width) + ScreenLayout.BASE_WIDTH * 0.81;
		energyBarBG.y = FlxG.height / 2;  // Adjust y position if needed for specific timeBarTypes
		energyBarBG.scrollFactor.set();
		energyBarBG.alpha = 0;
		energyBarBG.visible = false;
		energyBarBG.xAdd = -4;
		energyBarBG.yAdd = -4;
		energyBarBG.angle = 90;
		add(energyBarBG);

		energyBar = new FlxBar(energyBarBG.x, energyBarBG.y, RIGHT_TO_LEFT, Std.int(energyBarBG.width - 8), Std.int(energyBarBG.height - 8), this,
			'botEnergy', 0, 2);
		energyBar.scrollFactor.set();
		energyBar.numDivisions = 1000;
		energyBar.alpha = 0;
		energyBar.visible = false;
		energyBar.angle = 90;
		energyBar.createFilledBar(FlxColor.BLACK, FlxColor.WHITE);
		add(energyBar);
		energyBarBG.sprTracker = energyBar;

		energyTxt = new FlxText(ScreenLayout.contentLeft(FlxG.width) + ScreenLayout.BASE_WIDTH * 0.81, FlxG.height / 2, 400, "", 20);
		energyTxt.setFormat(Paths.font("vcr.ttf"), 20, FlxColor.WHITE, CENTER, OUTLINE,FlxColor.BLACK);
		energyTxt.scrollFactor.set();
		energyTxt.alpha = 0;
		energyTxt.borderSize = 1.25;
		energyTxt.visible = false;
		add(energyTxt);

		energyBarBG.cameras = energyBar.cameras = energyTxt.cameras = [camHUD];

		sustainNotes = new FlxTypedGroup<Note>();
		add(sustainNotes);

		strumLineNotes = new FlxTypedGroup<StrumNote>();
		add(strumLineNotes);

		notes = new FlxTypedGroup<Note>();
		add(notes);
		notes.visible = sustainNotes.visible = ClientPrefs.showNotes; //that was easier than expected

		add(grpNoteSplashes);
		add(grpHoldSplashes);

		if(ClientPrefs.timeBarType == 'Song Name' && ClientPrefs.timeBarStyle == 'VS Impostor')
		{
			timeTxt.size = 14;
		}

		SustainSplash.startCrochet = Conductor.stepCrochet;
		SustainSplash.frameRate = Math.floor(24 / 100 * SONG.bpm);
		if (!backend.LowMemory.policy().skipSongPreload)
		{
			// The experimental tier disables splashes; don't decode their
			// atlases just to seed the pools. They can still grow on demand.
			var splash:NoteSplash = new NoteSplash(100, 100, 0);
			grpNoteSplashes.add(splash);
			splash.alpha = 0.0001;

			var holdSplash:SustainSplash = new SustainSplash();
			grpHoldSplashes.add(holdSplash);
			holdSplash.visible = true;
			holdSplash.alpha = 0.0001;
		}

		playerStrums = new FlxTypedGroup<StrumNote>();
		opponentStrums = new FlxTypedGroup<StrumNote>();

		// trace ('Loading chart...');

		addVirtualPad(NONE, P);
		addVirtualPadCamera();
		if (virtualPad != null) virtualPad.visible = mobile.MobileControls.enabled;
		addMobileControls();

		if (dad.flixelTrail && dad.trailLength != null && dad.trailDelay != null && dad.trailAlpha != null && dad.trailDiff != null)
		{
			var dadTrail = new FlxTrail(dad, null, dad.trailLength, dad.trailDelay, dad.trailAlpha,
				dad.trailDiff); // nice //target, graphic, length, delay, alpha, diff
			insert(members.indexOf(dadGroup) - 1, dadTrail);
		}

		if (boyfriend.flixelTrail && boyfriend.trailLength != null && boyfriend.trailDelay != null && boyfriend.trailAlpha != null
			&& boyfriend.trailDiff != null)
		{
			var bfTrail = new FlxTrail(boyfriend, null, boyfriend.trailLength, boyfriend.trailDelay, boyfriend.trailAlpha, boyfriend.trailDiff); // nice
			insert(members.indexOf(boyfriendGroup) - 1, bfTrail);
		}
		generateSong(startOnTime);

		// Modchart runtime exists before scripts run so onCreate/onCreatePost
		// can add modifiers and schedule beat events.
		PlayStateModchart.setup(this);

		callOnLuas('onCreate');

		if (SONG.event7 == null || SONG.event7 == '') SONG.event7 == 'None';

		if (curSong.toLowerCase() == "guns") // added this to bring back the old 2021 fnf vibes, i wish the fnf fandom revives one day :(
		{
			final randomVar:Int = (ClientPrefs.noGunsRNG) ? 8 : Std.random(15);
			// trace(randomVar);
			if (randomVar == 8)
			{
				trace('AWW YEAH, ITS ASCENDING TIME');
				tankmanAscend = true;
			}
		}

		camFollow = FlxPoint.get();
		camFollowPos = new FlxObject();

		snapCamFollowToPos(camPos.x, camPos.y);
		camPos.put();

		if (prevCamFollow != null)
		{
			camFollow = prevCamFollow;
			prevCamFollow = null;
		}
		if (prevCamFollowPos != null)
		{
			camFollowPos = prevCamFollowPos;
			prevCamFollowPos = null;
		}
		add(camFollowPos);
		if (!songCharacterVisuals) _defaultCamZoom = 100;
		else
		{
			FlxG.camera.follow(camFollowPos, LOCKON, 1);
			FlxG.camera.zoom = defaultCamZoom;
			FlxG.camera.snapToTarget();

			FlxG.worldBounds.set(0, 0, FlxG.width, FlxG.height);
		}
		moveCameraSection();

		msTxt = new MSText(camHUD);
		insert(members.indexOf(strumLineNotes), msTxt);

		if (ClientPrefs.hitErrorBar && !ClientPrefs.hideHud)
		{
			final errorBar = new objects.HitErrorBar(hitOffsets, Conductor.safeZoneOffset, ClientPrefs.downScroll);
			errorBar.cameras = [camHUD];
			add(errorBar);
		}

		judgeTxt = new JudgeText(camHUD);
		add(judgeTxt);

		switch(ClientPrefs.healthBarStyle)
		{
			case 'Dave Engine':
				healthBarBG = new AttachedSprite('DnBHealthBar');

			case 'Doki Doki+':
				healthBarBG = new AttachedSprite('dokiHealthBar');

			default:
				healthBarBG = new AttachedSprite('healthBar');
		}

		healthBarBG.y = FlxG.height * 0.89;
		healthBarBG.screenCenter(X);
		healthBarBG.scrollFactor.set();
		healthBarBG.visible = !ClientPrefs.hideHud;
		healthBarBG.xAdd = -4;
		healthBarBG.yAdd = -4;
		add(healthBarBG);
		if(ClientPrefs.downScroll) healthBarBG.y = 0.11 * FlxG.height;

		healthBar = new FlxBar(healthBarBG.x + 4, healthBarBG.y + 4, RIGHT_TO_LEFT, Std.int(healthBarBG.width - 8), Std.int(healthBarBG.height - 8), this,
			'displayedHealth', 0, maxHealth);
		healthBar.scrollFactor.set();
		healthBar.visible = !ClientPrefs.hideHud;
		healthBar.alpha = ClientPrefs.healthBarAlpha;
		insert(members.indexOf(healthBarBG), healthBar);
		healthBarBG.sprTracker = healthBar;

		iconP1 = new HealthIcon(boyfriend.healthIcon, true);
		iconP1.y = healthBar.y - 75;
		iconP1.visible = !ClientPrefs.hideHud;
		iconP1.alpha = ClientPrefs.healthBarAlpha;
		add(iconP1);

		iconP2 = new HealthIcon(dad.healthIcon, false);
		iconP2.y = healthBar.y - 75;
		iconP2.visible = !ClientPrefs.hideHud;
		iconP2.alpha = ClientPrefs.healthBarAlpha;
		add(iconP2);
		reloadHealthBarColors(dad.healthColorArray, boyfriend.healthColorArray);

		if (ClientPrefs.smoothHealth) healthBar.numDivisions = Std.int(healthBar.width);

		if (SONG.player1.startsWith('bf') || SONG.player1.startsWith('boyfriend')) {
			final iconToChange:String = switch (ClientPrefs.bfIconStyle){
				case 'VS Nonsense V2': 'bfnonsense';
				case 'Doki Doki+': 'bfdoki';
				case 'Leather Engine': 'bfleather';
				case "Mic'd Up": 'bfmup';
				case "FPS Plus": 'bffps';
				case "OS 'Engine'": 'bfos';
				default: 'bf';
			}
			if (iconToChange != 'bf')
				iconP1.changeIcon(iconToChange);
		}

		if (ClientPrefs.timeBarType == 'Disabled') {
			timeBarBG.destroy();
			timeBar.destroy();
		}

		//figured i'd optimize the code for the enginewatermark creation. after all a lot of lines here were mostly the same

		EngineWatermark = new FlxText(ScreenLayout.contentLeft(FlxG.width) + 4, FlxG.height * 0.9 + 50, 0, "", 16);
		EngineWatermark.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, RIGHT, OUTLINE,FlxColor.BLACK);
		EngineWatermark.scrollFactor.set();
		EngineWatermark.text = SONG.song;
		add(EngineWatermark);

		switch(ClientPrefs.watermarkStyle)
		{
			// Keep the legacy style names for saved preferences/mods, but always
			// report the running Phoenix version rather than the upstream base.
			case 'Vanilla': EngineWatermark.text = SONG.song + " " + CoolUtil.difficultyString() + " | Phoenix v" + MainMenuState.phoenixEngineVersion;
			case 'Forever Engine':
				EngineWatermark.text = "Phoenix Engine v" + MainMenuState.phoenixEngineVersion;
				EngineWatermark.x = ScreenLayout.contentLeft(FlxG.width) + ScreenLayout.BASE_WIDTH - EngineWatermark.width - 5;
			case 'JS Engine':
				if (!ClientPrefs.downScroll) EngineWatermark.y = FlxG.height * 0.1 - 70;
				EngineWatermark.text = "Playing " + SONG.song + " on " + CoolUtil.difficultyString() + " - Phoenix v" + MainMenuState.phoenixEngineVersion;
			case 'Dave Engine':
				EngineWatermark.setFormat(Paths.font("comic.ttf"), 16, FlxColor.WHITE, RIGHT, OUTLINE,FlxColor.BLACK);
				EngineWatermark.text = SONG.song;
				EngineWatermark.y = healthBar.y + 50;

			default:
		}

		if (ClientPrefs.watermarkStyle == 'Hide' && EngineWatermark != null) EngineWatermark.visible = false;

		// Little platform badge riding on top of the watermark, so a clip or a
		// screenshot says which build it came from. It redraws itself for the
		// screen density it ends up on (see objects/PlatformIcon.hx), and the
		// 'Forever Engine' style hugs the right edge, so the badge follows the
		// text's right edge there instead of its left.
		if (ClientPrefs.platformWatermark && EngineWatermark != null)
		{
			platformIcon = new PlatformIcon();
			platformIcon.visible = EngineWatermark.visible;
			platformIcon.placeAbove(EngineWatermark, 3, ClientPrefs.watermarkStyle == 'Forever Engine');
			add(platformIcon);
		}

		// TODO: cleanup playstate, by moving most of this and other duplicate functions like healthbop, etc
		scoreTxt = new FlxText(0, healthBarBG.y + 50, FlxG.width, "", 20);
		scoreTxt.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, CENTER, OUTLINE,FlxColor.BLACK);
		scoreTxt.scrollFactor.set();
		scoreTxt.borderSize = 1;
		scoreTxt.visible = !ClientPrefs.hideHud;
		add(scoreTxt);

		var style:String = ClientPrefs.scoreStyle;
		var dadColors:Array<Int> = CoolUtil.getHealthColors(dad);

		// Configuration for each style
		var styleSettings = { // profiency using typedefs
			'JS Engine': {
				font: "vcr.ttf", size: 18, color: FlxColor.fromRGB(dadColors[0], dadColors[1], dadColors[2]),
				yOffset: null, borderSize: 2, xOverride: null
			},
			'Dave Engine': {
				font: "comic.ttf", size: 20, color: FlxColor.WHITE,
				yOffset: 40, borderSize: 1.25, xOverride: null
			},
			'Psych Engine': {
				font: "vcr.ttf", size: 20, color: FlxColor.WHITE,
				yOffset: 36, borderSize: 1.25, xOverride: null
			},
			'VS Impostor': {
				font: "vcr.ttf", size: 20, color: FlxColor.fromRGB(dadColors[0], dadColors[1], dadColors[2]),
				yOffset: 36, borderSize: 1.25, xOverride: null
			},
			'Doki Doki+': {
				font: "Aller_rg.ttf", size: 20, color: FlxColor.WHITE,
				yOffset: 48, borderSize: 1.25, xOverride: null
			},
			'TGT V4': {
				font: "calibri.ttf", size: 20, color: FlxColor.WHITE,
				yOffset: 48, borderSize: 1.25, xOverride: null
			},
			'Forever Engine': {
				font: "vcr.ttf", size: 18, color: FlxColor.WHITE,
				yOffset: 40, borderSize: 1.25, xOverride: null
			},
			'Vanilla': {
				font: "vcr.ttf", size: 16, color: FlxColor.WHITE,
				yOffset: 30, borderSize: 1.25, xOverride: 200
			}
		};

		// Apply settings if style is in the map
		if (Reflect.hasField(styleSettings, style)) {
			final s = Reflect.getProperty(styleSettings, style);
			if (s.yOffset != null) scoreTxt.y = healthBarBG.y + s.yOffset;
			if (s.xOverride != null) scoreTxt.x = s.xOverride;
			scoreTxt.setFormat(Paths.font(s.font), s.size, s.color, CENTER, OUTLINE, FlxColor.BLACK);
			scoreTxt.borderSize = s.borderSize;
			if (style == 'Forever Engine' || style == 'Vanilla') updateScore();
		}

		style = null;

		if (!songCharacterVisuals) {
			if (metadataOnly)
			{
				// Character-change events and scripts can still consult the tiny
				// stand-ins. Keep them valid until state teardown, but never draw
				// or update them; their groups are destroyed normally with the state.
				gfGroup.visible = dadGroup.visible = boyfriendGroup.visible = false;
				gfGroup.active = dadGroup.active = boyfriendGroup.active = false;
			}
			else
			{
				remove(dadGroup);
				remove(boyfriendGroup);
				remove(gfGroup);
				gfGroup.destroy();
				dadGroup.destroy();
				boyfriendGroup.destroy();
			}
		}

		renderedTxt = new FlxText(0, healthBarBG.y - 50, FlxG.width, "", 32);
		renderedTxt.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		renderedTxt.scrollFactor.set();
		renderedTxt.borderSize = 1.25;
		renderedTxt.cameras = [camHUD];
		renderedTxt.visible = ClientPrefs.showRendered;

		if (ClientPrefs.downScroll) renderedTxt.y = healthBar.y + 50;
		if (ClientPrefs.scoreStyle == 'VS Impostor') renderedTxt.y = healthBar.y + (ClientPrefs.downScroll ? 100 : -100);
		add(renderedTxt);

		//create default botplay text
		botplayTxt = new FlxText(ScreenLayout.contentLeft(FlxG.width) + 400, timeBarBG.y + 55, ScreenLayout.BASE_WIDTH - 800, "BOTPLAY", 32);
		botplayTxt.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
		botplayTxt.scrollFactor.set();
		botplayTxt.borderSize = 1.25;
		botplayTxt.visible = cpuControlled && (!ClientPrefs.hideHud && ClientPrefs.botTxtStyle != 'Hide');
		add(botplayTxt);
		if (ClientPrefs.downScroll)
			botplayTxt.y = timeBarBG.y - 78;

		// just because, people keep making issues about it
		try{
			var botStyle = ClientPrefs.botTxtStyle;
			switch(botStyle)
			{
				case 'Vanilla': //Do nothing.
				case 'JS Engine':
					botplayTxt.text = 'Botplay Mode';
					botplayTxt.borderSize = 1.5;

				case 'Doki Doki+':
					botplayTxt.setFormat(Paths.font("Aller_rg.ttf"), 32, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
				case 'TGT V4':
					botplayTxt.setFormat(Paths.font("calibri.ttf"), 32, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
				case 'Dave Engine':
					botplayTxt.setFormat(Paths.font("comic.ttf"), 32, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
				case 'VS Impostor':
					botplayTxt.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.fromRGB(dadColors[0], dadColors[1], dadColors[2]), CENTER, OUTLINE, FlxColor.BLACK);
			}
		}
		catch(e){
			trace("Failed to display/create botplayTxt: " + e);
		}
		if (botplayTxt != null){
			if (!cpuControlled && practiceMode) {
				botplayTxt.text = 'Practice Mode';
				botplayTxt.visible = true;
			}
		}

		if (ClientPrefs.hideHud) {
			final hudItems:Array<Dynamic> = [scoreTxt, botplayTxt, healthBarBG, healthBar, iconP2, iconP1, timeBarBG, timeBar, timeTxt];
			for (item in hudItems) if (item != null) item.visible = false;
		}

		final noteCamera:FlxCamera = camNotes != null ? camNotes : camHUD;
		strumLineNotes.cameras = [noteCamera];
		grpNoteSplashes.cameras = [noteCamera];
		grpHoldSplashes.cameras = [noteCamera];
		sustainNotes.cameras = [noteCamera];
		notes.cameras = [noteCamera];
		healthBar.cameras = [camHUD];
		healthBarBG.cameras = [camHUD];
		iconP1.cameras = [camHUD];
		iconP2.cameras = [camHUD];
		if (EngineWatermark != null) EngineWatermark.cameras = [camHUD];
		if (platformIcon != null) platformIcon.cameras = [camHUD];
		if (scoreTxt != null) scoreTxt.cameras = [camHUD];
		if (botplayTxt != null) botplayTxt.cameras = [camHUD];
		timeBar.cameras = [camHUD];
		timeBarBG.cameras = [camHUD];
		timeTxt.cameras = [camHUD];
		popUpGroup.cameras = [camHUD];
		timingGroup.cameras = [camHUD];

		ramGraph = new RamGraph(ScreenLayout.contentLeft(FlxG.width) + 8, 52);
		ramGraph.cameras = [camOther];
		ramGraph.setEnabled(ClientPrefs.showRamGraph);
		add(ramGraph);

		startingSong = true;
		MusicBeatState.windowNameSuffix = " - " + SONG.song + " " + (isStoryMode ? "(Story Mode)" : "(Freeplay)");

		#if (LUA_ALLOWED || PYTHON_ALLOWED || HSCRIPT_ALLOWED)
		for (notetype in noteTypeMap.keys())
		{
			#if LUA_ALLOWED
			startLuasOnFolder('custom_notetypes/' + notetype + '.lua');
			#else
			PlayStateScripts.noteUnsupportedLua('custom_notetypes/' + notetype + '.lua');
			#end
			#if PYTHON_ALLOWED
			startPythonScriptOnFolder('custom_notetypes/' + notetype + '.py');
			#end
			#if HSCRIPT_ALLOWED
			startHScriptOnFolder('custom_notetypes/' + notetype);
			#end
		}
		for (event in eventPushedMap.keys())
		{
			#if LUA_ALLOWED
			startLuasOnFolder('custom_events/' + event + '.lua');
			#else
			PlayStateScripts.noteUnsupportedLua('custom_events/' + event + '.lua');
			#end
			#if PYTHON_ALLOWED
			startPythonScriptOnFolder('custom_events/' + event + '.py');
			#end
			#if HSCRIPT_ALLOWED
			startHScriptOnFolder('custom_events/' + event);
			#end
		}
		#end
		noteTypeMap.clear();
		noteTypeMap = null;
		eventPushedMap.clear();
		eventPushedMap = null;

		if(eventNotes.length > 1)
		{
			for (event in eventNotes) event.strumTime -= eventNoteEarlyTrigger(event);
			eventNotes.sort(sortByTime);
		}

		// SONG SPECIFIC SCRIPTS
		#if (LUA_ALLOWED || PYTHON_ALLOWED || (HSCRIPT_ALLOWED && sys))
		var filesPushed:Array<String> = [];
		#if HSCRIPT_ALLOWED
		var hscriptFilesPushed:Array<String> = [];
		#end
		var foldersToCheck:Array<String> = [Paths.getPreloadPath('data/' + Paths.formatToSongPath(SONG.song) + '/')];

		#if MODS_ALLOWED
		foldersToCheck.insert(0, Paths.mods('data/' + Paths.formatToSongPath(SONG.song) + '/'));
		if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			foldersToCheck.insert(0, Paths.mods(Mods.currentModDirectory + '/data/' + Paths.formatToSongPath(SONG.song) + '/'));

		for(mod in Mods.getGlobalMods())
			foldersToCheck.insert(0, Paths.mods(mod + '/data/' + Paths.formatToSongPath(SONG.song) + '/' ));// using push instead of insert because these should run after everything else
		#end

		LuaDiagnostics.beginScan('song scripts', foldersToCheck);
		LuaDiagnostics.reviewSongFolders(foldersToCheck);
		for (folder in foldersToCheck)
		{
			LuaDiagnostics.reviewFolder(folder, filesPushed);
			if(FileSystem.exists(folder))
			{
				var folderFiles:Array<String> = FileSystem.readDirectory(folder);
				#if HSCRIPT_ALLOWED
				var hscriptChoices:Map<String, String> = [];
				for (file in folderFiles)
				{
					if(HScript.isHScriptFile(file))
					{
						var baseName:String = HScript.scriptBaseName(file);
						if(!hscriptChoices.exists(baseName) || file.toLowerCase().endsWith('.hx'))
							hscriptChoices.set(baseName, file);
					}
				}
				#end
				for (file in folderFiles)
				{
					#if LUA_ALLOWED
					if(file.endsWith('.lua') && !filesPushed.contains(file))
					{
						new FunkinLua(folder + file);
						filesPushed.push(file);
					}
					#end
					#if PYTHON_ALLOWED
					if(file.endsWith('.py') && !filesPushed.contains(file))
					{
						new PythonScript(folder + file);
						filesPushed.push(file);
					}
					#end
					#if HSCRIPT_ALLOWED
					if(HScript.isHScriptFile(file) && hscriptChoices.get(HScript.scriptBaseName(file)) == file
						&& !hscriptFilesPushed.contains(HScript.scriptBaseName(file)) && !filesPushed.contains(file))
					{
						HScript.fromFile(folder + file);
						hscriptFilesPushed.push(HScript.scriptBaseName(file));
						filesPushed.push(file);
					}
					#end
				}
			}
		}
		#end

		RecalculateRating();

		if(!ClientPrefs.controllerMode)
		{
			FlxG.stage.addEventListener(KeyboardEvent.KEY_DOWN, onKeyPress);
			FlxG.stage.addEventListener(KeyboardEvent.KEY_UP, onKeyRelease);
		}

		#if android
		hardwareKeyHandler = onHardwareKey;
		AndroidHardwareInput.onKey.add(hardwareKeyHandler);
		#end

		//PRECACHING THINGS THAT GET USED FREQUENTLY TO AVOID LAGSPIKES
		final minimalPrecache:Bool = backend.LowMemory.policy().minimalGameplayPrecache;
		if (hitSoundString != "none" && (!minimalPrecache || ClientPrefs.hitsoundVolume > 0))
			hitsound = FlxG.sound.load(Paths.sound("hitsounds/" + Std.string(hitSoundString).toLowerCase()));
		if(ClientPrefs.hitsoundVolume > 0) Paths.sound('hitsound');
		// `hitSoundString` is "none" whenever the player picked the silent hit
		// sound (a stripped build has no hitsound folder, or the low-memory
		// profile skipped the precache): `hitsound` then stays null, and these
		// two lines used to throw #1009 during create() and abort the song boot.
		if (hitsound != null)
		{
			hitsound.volume = ClientPrefs.hitsoundVolume;
			hitsound.pitch = playbackRate;
		}
		if (!minimalPrecache || ClientPrefs.missSoundEnabled)
			for (i in 1...4) Paths.sound('missnote$i');
		//The alphabet is either a spritesheet or glyphs rasterized from a font; cache the one
		//the player actually uses (see objects.AlphabetFont), unless minimalGameplayPrecache
		//defers pause-menu font/atlas decoding until the player actually pauses.
		if (!minimalPrecache)
		{
			if (AlphabetFont.currentUsesImages()) Paths.image('alphabet');
			else AlphabetFontRenderer.warmUp();
		}

		if (PauseSubState.songName != null)
			Paths.music(PauseSubState.songName);
		else if(ClientPrefs.pauseMusic != 'None')
			Paths.music(Paths.formatToSongPath(ClientPrefs.pauseMusic));

		cacheCountdown();
		PlayStateMetronome.cache(this);
		cachePopUpScore();

		// [P3] Shader warm-up: compile what this stage/song declares while the
		// loading screen is still up, so the first bop doesn't stall on the driver.
		PlayStateShaders.warmUp(this, stageData);

		startCallback();

		resetRPC();
		// Every create-time script has been loaded (or refused) by now.
		LuaDiagnostics.reportSummary();
		callOnLuas('onCreatePost');
		stagesFunc(function(stage:BaseStage) stage.createPost());

		super.create();
		Paths.clearUnusedMemory();

		// Stage dim (Options -> Visuals and UI). Created last on purpose: `createPost()`
		// and the `onCreatePost` scripts above add stage props, and the overlay has to
		// sit above everything camGame draws. See PlayStateStageDim.
		PlayStateAccessibility.setup(this);
		PlayStateStageDim.setup(this);
		// Lane underlay (Options -> Visuals and UI). Shares the notes/HUD camera with
		// the strums and is inserted below them; see PlayStateLaneUnderlay.
		PlayStateLaneUnderlay.setup(this);

		startingTime = haxe.Timer.stamp();

		// Offline video rendering intentionally runs at a non-real-time pace.
		if (ClientPrefs.adaptivePerformance && !ffmpegMode)
			adaptivePerformance = new PlayStateAdaptivePerformance(this);

		#if android
		// Android media session / audio focus / wake lock integration.
		PlayStateAndroidMedia.start(this);
		#end
	}

	#if SHADERS_ALLOWED
	public var runtimeShaders:Map<String, Array<String>> = new Map<String, Array<String>>();
	public function createRuntimeShader(shaderName:String):ErrorHandledRuntimeShader
	{
		return PlayStateScripts.createRuntimeShader(this, shaderName);
	}

	public function initLuaShader(name:String)
	{
		return PlayStateScripts.initLuaShader(this, name);
	}
	#end

	inline function set_songSpeed(value:Float):Float
	{
		songSpeed = value;
		noteKillOffset = 350 / songSpeed;
		return value;
	}

	inline function set_playbackRate(value:Float):Float
	{
		#if FLX_PITCH
		if(generatedMusic)
		{
			vocals.pitch = opponentVocals.pitch = value;
			PlayStateExtraVocals.setPitchAll(extraVocals, value);
			FlxG.sound.music.pitch = value;
		}
		playbackRate = value;
		FlxG.animationTimeScale = value;
		#if debug
		trace('Anim speed: ' + FlxG.animationTimeScale);
		#end
		Conductor.safeZoneOffset = (ClientPrefs.safeFrames / 60) * 1000 * value;
		setOnLuas('playbackRate', playbackRate);
		#else
		playbackRate = 1.0;
		#end
		return playbackRate;
	}

	inline function set_polyphony(value:Float, which:Int):Float
	{
		switch (which) {
		    case 0:
		        polyphonyOppo = value;
		        polyphonyBF = value;
		    case 1:
		        polyphonyOppo = value;
		    case 2:
		        polyphonyBF = value;
		    // just in case, as an anti-crash prevention maybe?
		    default:
				polyphonyOppo = value;
		        polyphonyBF = value;
		}
		return value;
	}

	inline function get_defaultCamZoom():Float
	{
		return _defaultCamZoom;
	}

	inline function set_defaultCamZoom(value:Float):Float
	{
		cameraTwn?.cancel();

		if (camZooming) {
			cameraTwn = FlxTween.tween(this, {_defaultCamZoom: value}, 2 / playbackRate / camZoomingDecay, {ease: FlxEase.expoOut, onComplete:
				function (twn:FlxTween) {
					cameraTwn = null;
				}
			});
		} else {
			_defaultCamZoom = value;
			cameraTwn = FlxTween.tween(FlxG.camera, {zoom: value}, 2 / playbackRate / camZoomingDecay, {ease: FlxEase.expoOut, onComplete:
				function (twn:FlxTween) {
					cameraTwn = null;
				}
			});
		}
		return value;
	}

	public function addTextToDebug(text:String, color:FlxColor, echo:Bool = true) {
		PlayStateScripts.addTextToDebug(this, text, color, echo);
	}

	public function reloadHealthBarColors(leftColorArray:Array<Int>, rightColorArray:Array<Int>) {
		healthBar.createFilledBar(FlxColor.fromRGB(leftColorArray[0], leftColorArray[1], leftColorArray[2]),
		FlxColor.fromRGB(rightColorArray[0], rightColorArray[1], rightColorArray[2]));

		healthBar.updateBar();
	}

	public function addCharacterToList(newCharacter:String, type:Int) {
		PlayStateCharacters.addCharacterToList(this, newCharacter, type);
	}

	function startCharacterLua(name:String)
	{
		PlayStateCharacters.startCharacterLua(this, name);
	}

	public function addShaderToCamera(cam:String,effect:Dynamic){//STOLE FROM ANDROMEDA	// actually i got it from old psych engine
		PlayStateScripts.addShaderToCamera(this, cam, effect);
	}

	public function removeShaderFromCamera(cam:String,effect:Dynamic){
		PlayStateScripts.removeShaderFromCamera(this, cam, effect);
	}

	public function clearShaderFromCamera(cam:String){
		PlayStateScripts.clearShaderFromCamera(this, cam);
	}

	public function getLuaObject(tag:String, text:Bool=true):FlxSprite {
		return PlayStateScripts.getLuaObject(this, tag, text);
	}

	function startCharacterPos(char:Character, ?gfCheck:Bool = false) {
		PlayStateCharacters.startCharacterPos(this, char, gfCheck);
	}

	/***************/
	/*    VIDEO    */
	/***************/
	public var videoCutscene:VideoSprite = null;
	public function startVideo(name:String, ?library:String = null, ?callback:Void->Void = null, forMidSong:Bool = false, canSkip:Bool = true, loop:Bool = false, playOnLoad:Bool = true)
	{
		return PlayStateCutscenes.startVideo(this, name, library, callback, forMidSong, canSkip, loop, playOnLoad);
	}

	public function startAndEnd()
	{
		PlayStateCutscenes.startAndEnd(this);
	}

	var dialogueCount:Int = 0;
	public var psychDialogue:DialogueBoxPsych;
	//You don't have to add a song, just saying. You can just do "startDialogue(dialogueJson);" and it should work
	public function startDialogue(dialogueFile:DialogueFile, ?song:String = null):Void
	{
		PlayStateCutscenes.startDialogue(this, dialogueFile, song);
	}

	public function changeTheSettingsBitch() {
		PlayStatePlayback.changeTheSettingsBitch(this);
	}

	var startTimer:FlxTimer;
	var finishTimer:FlxTimer = null;

	// For being able to mess with the sprites on Lua
	public var countdownReady:FlxSprite;
	public var countdownSet:FlxSprite;
	public var countdownGo:FlxSprite;
	public static var startOnTime:Float = 0;
	public static var startOnTimeRate:Null<Float> = null;
	public static var startOnTimeHealth:Null<Float> = null;
	public static var startOnTimePractice:Null<Bool> = null;
	public static var startOnTimeBotplay:Null<Bool> = null;

	function cacheCountdown()
	{
		PlayStateCountdown.cacheCountdown(this);
	}

	public static function formatNumber(number:Float, ?decimals:Bool = false):String //simplified number formatting
	{
		return (number < 10e11 ? FlxStringUtil.formatMoney(number, false) : CoolUtil.formatCompactNumber(number));
	}

	public function startCountdown():Void
	{
		PlayStateCountdown.startCountdown(this);
	}

	inline private function createCountdownSprite(image:String, antialias:Bool):FlxSprite
	{
		return PlayStateCountdown.createCountdownSprite(this, image, antialias);
	}

	public function addBehindGF(obj:FlxObject)
	{
		PlayStateNoteHelpers.addBehindGF(this, obj);
	}
	public function addBehindBF(obj:FlxObject)
	{
		PlayStateNoteHelpers.addBehindBF(this, obj);
	}
	public function addBehindDad (obj:FlxObject)
	{
		PlayStateNoteHelpers.addBehindDad(this, obj);
	}

	public function clearNotesBefore(time:Float)
	{
		PlayStateNoteHelpers.clearNotesBefore(this, time);
	}

	var comboInfo = ClientPrefs.showComboInfo;
	var showNPS = ClientPrefs.showNPS;
	var missString:String = '';
	public dynamic function updateScore(miss:Bool = false)
	{
		PlayStateRating.updateScore(this, miss);
	}

	public function setSongTime(time:Float)
	{
		PlayStatePlayback.setSongTime(this, time);
	}

	public function startNextDialogue() {
		PlayStateCutscenes.startNextDialogue(this);
	}

	public function skipDialogue() {
		PlayStateCutscenes.skipDialogue(this);
	}

	function startSong():Void
	{
		PlayStatePlayback.startSong(this);
	}

	var ogSongSpeed:Float = 0;
	public function lerpSongSpeed(num:Float, time:Float):Void
	{
		PlayStatePlayback.lerpSongSpeed(this, num, time);
	}

	var stair:Int = 0;
	var firstNoteData:Int = 0;
	var assignedFirstData:Bool = false;
	private var noteTypeMap:Map<String, Bool> = new Map<String, Bool>();
	private var eventPushedMap:Map<String, Bool> = new Map<String, Bool>();
	private function generateSong(?startingPoint:Float = 0):Void
	{
		PlayStateChartLoader.generateSong(this, startingPoint);
	}

	// called only once per different event (Used for precaching)
	function eventPushed(event:EventNote) {
		PlayStateEvents.eventPushed(this, event);
	}

	function eventPushedUnique(event:EventNote) {
		PlayStateEvents.eventPushedUnique(this, event);
	}

	function eventNoteEarlyTrigger(event:EventNote):Float {
		return PlayStateEvents.eventNoteEarlyTrigger(this, event);
	}

	function sortByTime(Obj1:Dynamic, Obj2:Dynamic):Int
	{
		return PlayStateEvents.sortByTime(this, Obj1, Obj2);
	}

	function sortNotesByTime(Obj1:Note, Obj2:Note):Int {
		return PlayStateEvents.sortNotesByTime(this, Obj1, Obj2);
	}

	public var skipArrowStartTween:Bool = false; //for lua
	private function generateStaticArrows(player:Int):Void
	{
		PlayStateNoteHelpers.generateStaticArrows(this, player);
	}

	override function openSubState(SubState:flixel.FlxSubState)
	{
		if (adaptivePerformance != null) adaptivePerformance.resetSamples();
		stagesFunc(function(stage:BaseStage) stage.openSubState(SubState));
		if (paused)
		{
			backend.Metronome.stop();
			if (FlxG.sound.music != null)
			{
				FlxG.sound.music.pause();
				pauseVocals();
			}
			FlxTimer.globalManager.forEach(function(tmr:FlxTimer) if(!tmr.finished) tmr.active = false);
			FlxTween.globalManager.forEach(function(twn:FlxTween) if(!twn.finished) twn.active = false);
		}

		#if android
		// Menus opened over gameplay (pause, game over, ...) get the system volume keys back.
		PlayStateHardwareInput.syncVolumeKeys(this, true);
		#end

		PlayStateHaptics.cancel();
		super.openSubState(SubState);
	}

	public var canResync:Bool = true;
	override function closeSubState()
	{
		if (adaptivePerformance != null) adaptivePerformance.resetSamples();
		stagesFunc(function(stage:BaseStage) stage.closeSubState());
		if (paused)
		{
			// The unpause call sites in PauseSubState mark the intent; every other
			// pause-substate close (End Song, Skip Time forward, charting) resumes
			// instantly, exactly like it did before this option existed.
			final wantsCountdown:Bool = resumeCountdownWanted;
			resumeCountdownWanted = false;

			if (wantsCountdown && ResumeCountdownMath.shouldRun(ClientPrefs.resumeCountdown, paused, startingSong, canResync, ffmpegMode))
				PlayStateResume.begin(this); // defers the resume to the GO tick
			else
				PlayStateResume.finish(this); // instant resume
		}
		else
		{
			resumeCountdownWanted = false;
		}

		super.closeSubState();
	}

	override public function onFocus():Void
	{
		if (adaptivePerformance != null) adaptivePerformance.setFocused(true);
		try {if (health > 0 && !paused) resetRPC(Conductor.songPosition > 0.0);}
		catch(e) {};
		super.onFocus();
	}

	override public function onFocusLost():Void
	{
		if (adaptivePerformance != null) adaptivePerformance.setFocused(false);
		PlayStateHaptics.cancel();
		#if DISCORD_ALLOWED
		try {if (health > 0 && !paused && autoUpdateRPC && FlxG.autoPause) DiscordClient.changePresence(detailsPausedText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter());}
		catch(e) {};
		#end

		super.onFocusLost();
	}

	// Updating Discord Rich Presence.
	public var autoUpdateRPC:Bool = true; //performance setting for custom RPC things
	function resetRPC(?showTime:Bool = false)
	{
		#if DISCORD_ALLOWED
		if(!autoUpdateRPC) return;

		if (showTime)
			DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter(), true, songLength - Conductor.songPosition - ClientPrefs.noteOffset);
		else
			DiscordClient.changePresence(detailsText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter());
		#end
	}

	function resyncVocals():Void
	{
		PlayStatePlayback.resyncVocals(this);
	}

	public var paused:Bool = false;
	public var canReset:Bool = true;
	var startedCountdown:Bool = false;
	var canPause:Bool = true;

	public var takenTime:Float = haxe.Timer.stamp();
	public var totalRenderTime:Float = 0;

	var noteLimit = ClientPrefs.maxNotes;
	var limitNC = 0;
	public var amountOfRenderedNotes:Float = 0;
	public var maxRenderedNotes:Float = 0;
	public var skippedCount:Float = 0;
	public var maxSkipped:Float = 0;

	var canUseBotEnergy:Bool = false;
	var usingBotEnergy:Bool = false;
	var noEnergy:Bool = false;
	var holdingBotEnergyBind:Bool = false;
	var strumsHeld:Array<Bool> = [false, false, false, false];
	var strumHeldAmount:Int = 0;
	var holdArray:Array<Bool> = [false, false, false, false];
	#if android
	// Hardware triggers (volume keys) currently held, per note lane; see PlayStateHardwareInput.
	var hardwareHeld:Array<Bool> = [false, false, false, false];
	var hardwareKeyHandler:Int->Bool->Void = null;
	#end
	var pressArray:Array<Bool> = [false, false, false, false];
	var releaseArray:Array<Bool> = [false, false, false, false];
	var notesBeingHit:Bool = false;
	var notesBeingMissed:Bool = false;
	var hitResetTimer:Float = 0;
	var missResetTimer:Float = 0;
	var botEnergyCooldown:Float = 0;
	var energyDrainSpeed:Float = 1;
	var energyRefillSpeed:Float = 1;

	override public function update(elapsed:Float)
	{
		#if android
		PlayStateHardwareInput.syncVolumeKeys(this);
		#end
		// Device benchmark: starts the measurement once the instrumental starts
		// and force-ends the fixed run if it never completes.
		if (backend.Benchmark.active)
			backend.Benchmark.tick();
		// #88: the ghosts are pooled now, so dead ones stay in their group as pool
		// members instead of being removed (and destroyed) every frame. That also
		// drops the three per-frame `forEachDead` closures.
		grpCrossFade.update(elapsed);
		grpGFCrossFade.update(elapsed);
		grpBFCrossFade.update(elapsed);

		if (ffmpegMode) elapsed = 1 / ClientPrefs.targetFPS;
		if (screenshader.enabled)
		{
			if(disableTheTripperAt <= curStep || isDead)
				disableTheTripper = true;

			if(disableTheTripper)
			{
				screenshader.shader.waveAmplitude -= (elapsed / 2);
			}

			if (screenshader.shader.waveAmplitude > 0)
				screenshader.update(elapsed);
			else 
			{
				removeShaderFromCamera('camGame', screenshader);
				screenshader.enabled = false;
			}
			// FlxG.watch.addQuick("RainbowShaderAmp", screenshader.shader.waveAmplitude);
		}

		if (!cpuControlled && canUseBotEnergy)
		{
			if (controls.BOT_ENERGY_P && !noEnergy)
			{
				usingBotEnergy = true;
			}
			else
			{
				usingBotEnergy = false;
			}
			if (notesBeingHit && hitResetTimer >= 0)
			{
				health += elapsed / 2;
				hitResetTimer -= elapsed * playbackRate;
				if (hitResetTimer <= 0) notesBeingHit = false;
				if (missResetTimer > 0) missResetTimer -= 0.01 / (ClientPrefs.framerate / 60) * playbackRate;
			}
			if (notesBeingMissed && missResetTimer >= 0)
			{
				if (missResetTimer > 0.1) missResetTimer = 0.1;
				health -= missResetTimer / (ClientPrefs.framerate / 60) * playbackRate;
				missResetTimer -= elapsed * playbackRate;
				if (missResetTimer <= 0) notesBeingMissed = false;
			}
			if (usingBotEnergy)
				botEnergy -= (elapsed / 5) * strumHeldAmount * energyDrainSpeed * playbackRate;
			else
				botEnergy += (elapsed / 5) * energyRefillSpeed * playbackRate;

			if (botEnergy > 2) botEnergy = 2;

			if (botEnergy <= 0 && !noEnergy)
			{
				botEnergyCooldown = 1;
				noEnergy = true;
			}

			if (noEnergy)
			{
				botEnergyCooldown -= elapsed;
				if (botEnergyCooldown <= 0)
				{
					if (!controls.BOT_ENERGY_P)
						noEnergy = false;
				}
			}
		}

		if (botEnergy > 0.2 && botEnergy < 1.8) energyBar.color = energyTxt.color = 0xFF0094FF;
		if (botEnergy < 0.2) energyBar.color = energyTxt.color = 0xFFC60000;
		if (botEnergy > 1.8) energyBar.color = energyTxt.color = 0xFF00BC12;

		energyTxt.text = (botEnergy < 2 ? FlxMath.roundDecimal(botEnergy * 50, 0) + '%' : 'Full');
		energyTxt.y = (FlxG.height / 1.3) - (botEnergy * 50 * 4);

		// #88: the `[elapsed]` literal is allocated by the caller, so skipping the
		// dispatch when no script is loaded removes a per-frame array (plus the two
		// more that callOnScripts builds for its default arguments).
		if (hasActiveScripts()) callOnLuas('onUpdate', [elapsed]);
		// Receptors move before notes follow them (see PlayStateModchart).
		PlayStateModchart.updateStrums(this, elapsed);
		final stateUpdateHotspot = debug.profiler.HotspotProfiler.begin("PlayState: Flixel state/group update");
		super.update(elapsed);
		debug.profiler.HotspotProfiler.end(stateUpdateHotspot);

		// Stage dim reads the camera after `super.update()`, so this frame's zoom,
		// angle and scroll are final. No-op (one comparison) while the option is off.
		PlayStateAccessibility.sync(this, elapsed);
		PlayStateStageDim.sync(this);
		// Lane underlay spans the player's strums, which can move on resize/middlescroll.
		PlayStateLaneUnderlay.sync(this);

		if (tankmanAscend && curStep > 895 && curStep < 1151) camGame.zoom = 0.8;

		if(!inCutscene && songCharacterVisuals) {
			final lerpVal:Float = CoolUtil.boundTo(elapsed * 2.4 * cameraSpeed * playbackRate, 0, 1);
			camFollowPos.setPosition(FlxMath.lerp(camFollowPos.x, camFollow.x, lerpVal), FlxMath.lerp(camFollowPos.y, camFollow.y, lerpVal));
			if (songCharacterVisuals && !boyfriendIdled) {
				if(!startingSong && !endingSong && boyfriend.animation.curAnim != null && boyfriend.animation.curAnim.name.startsWith('idle')) {
					boyfriendIdleTime += elapsed;
					if(boyfriendIdleTime >= 0.15) { // Kind of a mercy thing for making the achievement easier to get as it's apparently frustrating to some playerss
						boyfriendIdled = true;
					}
				} else {
					boyfriendIdleTime = 0;
				}
			}
		}
		PlayStateRating.updateNps(this);

		if (scoreTxtUpdateFrame > 0) scoreTxtUpdateFrame = 0;
		if (popUpsFrame > 0) popUpsFrame = 0;
		if (missRecalcsPerFrame > 0) missRecalcsPerFrame = 0;
		strumsHit = [false, false, false, false, false, false, false, false];
		for (i in 0...splashesPerFrame.length)
			if (splashesPerFrame[i] > 0) splashesPerFrame[i] = 0;

		if (hitImagesFrame > 0) hitImagesFrame = 0;

		if (lerpingScore) updateScore();
		if (shownScore != songScore && ClientPrefs.scoreStyle == 'JS Engine' && Math.abs(shownScore - songScore) >= 10) {
			shownScore = FlxMath.lerp(shownScore, songScore, 0.2 / ((!ffmpegMode ? ClientPrefs.framerate : targetFPS) / 60));
				lerpingScore = true; // Indicate that lerping is in progress
		} else {
			shownScore = songScore;
			lerpingScore = false;
			updateScore(); //Update scoreTxt one last time
		}

			if (!opponentChart) displayedHealth = ClientPrefs.smoothHealth ? FlxMath.lerp(displayedHealth, health, 0.1 / ((!ffmpegMode ? ClientPrefs.framerate : targetFPS) / 60)) : health;
			else displayedHealth = ClientPrefs.smoothHealth ? FlxMath.lerp(displayedHealth, maxHealth - health, 0.1 / ((!ffmpegMode ? ClientPrefs.framerate : targetFPS) / 60)) : maxHealth - health;

		// Skip setting per-frame decimal beat/step when no scripts are listening,
		// avoiding boxing of Floats to Dynamic on every frame.
		if (hasActiveScripts()) {
			setOnLuas('curDecStep', curDecStep);
			setOnLuas('curDecBeat', curDecBeat);
		}

		if(botplayTxt != null && botplayTxt.visible && ClientPrefs.botTxtFade) {
			botplaySine += 180 * elapsed;
			botplayTxt.alpha = 1 - Math.sin((Math.PI * botplaySine) / 180 * playbackRate);
		}
		if(botplayTxt != null && cpuControlled && !botplayUsed) botplayUsed = true;

		final pauseTriggered:Bool = controls.PAUSE
			#if android
			|| FlxG.android.justPressed.BACK
			|| backend.TouchlessUI.isBackPressed()
			|| backend.TouchlessUI.isMenuPressed()
			|| FlxG.keys.justPressed.MENU
			|| FlxG.gamepads.anyJustPressed(flixel.input.gamepad.FlxGamepadInputID.BACK)
			#end;


		final controllerPause = play.helpers.ControllerPausePolicy.shouldPause(ClientPrefs.pauseOnControllerDisconnect,
			controllerDisconnectPending, startedCountdown, canPause, paused, endingSong, ffmpegMode || cpuControlled);
		controllerDisconnectPending = false;
		if ((pauseTriggered || controllerPause) && startedCountdown && canPause && !heyStopTrying)
		{
			final ret:Dynamic = callOnLuas('onPause', null, false);
			#if (LUA_ALLOWED || PYTHON_ALLOWED)
			if(ret != FunkinLua.Function_Stop)
				openPauseMenu();
			#else
			openPauseMenu();
			#end
		}

		if (FlxG.keys.anyJustPressed(debugKeysChart) && !endingSong && !inCutscene)
		{
			if (SONG.event7 != null && SONG.event7 != "---" && SONG.event7 != '' && SONG.event7 != 'None')
			switch(SONG.event7)
				{
				case "---" | null | '' | 'None':
				if (!ClientPrefs.antiCheatEnable)
				{
				openChartEditor();
				}
				else
				{
				PlayState.SONG = Song.loadFromJson('Anti-cheat-song', 'Anti-cheat-song');
				LoadingState.loadAndSwitchState(PlayState.new);
				}
				case "Game Over":
					health = 0;
				case "Go to Song":
						PlayState.SONG = Song.loadFromJson(SONG.event7Value + (CoolUtil.difficultyString() == 'NORMAL' ? '' : '-' + CoolUtil.difficulties[storyDifficulty]), SONG.event7Value);
				LoadingState.loadAndSwitchState(PlayState.new);
				case "Close Game":
					System.exit(0);
				case "Play Video":
					updateTime = false;
					FlxG.sound.music.volume = 0;
					vocals.volume = opponentVocals.volume = 0;
					vocals.stop();
					opponentVocals.stop();
					PlayStateExtraVocals.setVolumeAll(extraVocals, 0);
					PlayStateExtraVocals.stopAll(extraVocals);
					FlxG.sound.music.stop();
					KillNotes();
					heyStopTrying = true;

					var bg = new FlxSprite(-FlxG.width, -FlxG.height).makeGraphic(FlxG.width * 3, FlxG.height * 3, FlxColor.BLACK);
					add(bg);
					bg.cameras = [camHUD];
					startVideo(SONG.event7Value, function() #if sys Sys.exit(0) #else {} #end);
				}
			else if (!ClientPrefs.antiCheatEnable)
				{
					openChartEditor();
				}
				else
				{
					PlayState.SONG = Song.loadFromJson('Anti-cheat-song', 'Anti-cheat-song');
					LoadingState.loadAndSwitchState(PlayState.new);
				}
		}


		var p1Frames:Int = iconP1.animation.numFrames;
		if (p1Frames >= 4) {
			// Unlimited health-icon strips (CNE-style): map health to a frame
			// index linearly across the available frames.
			var idx:Int = Std.int((100 - healthBar.percent) / 100 * (p1Frames - 1));
			if (idx < 0) idx = 0;
			if (idx > p1Frames - 1) idx = p1Frames - 1;
			iconP1.animation.curAnim.curFrame = idx;
		} else if (p1Frames == 3) {
			if (healthBar.percent < 20)
				iconP1.animation.curAnim.curFrame = 1;
			else if (healthBar.percent > 80)
				iconP1.animation.curAnim.curFrame = 2;
			else
				iconP1.animation.curAnim.curFrame = 0;
		}
		else {
			if (healthBar.percent < 20)
				iconP1.animation.curAnim.curFrame = 1;
			else
				iconP1.animation.curAnim.curFrame = 0;
		}
		var p2Frames:Int = iconP2.animation.numFrames;
		if (p2Frames >= 4) {
			var idx:Int = Std.int(healthBar.percent / 100 * (p2Frames - 1));
			if (idx < 0) idx = 0;
			if (idx > p2Frames - 1) idx = p2Frames - 1;
			iconP2.animation.curAnim.curFrame = idx;
		} else if (p2Frames == 3) {
			if (healthBar.percent > 80)
				iconP2.animation.curAnim.curFrame = 1;
			else if (healthBar.percent < 20)
				iconP2.animation.curAnim.curFrame = 2;
			else
				iconP2.animation.curAnim.curFrame = 0;
		} else {
			if (healthBar.percent > 80)
				iconP2.animation.curAnim.curFrame = 1;
			else
				iconP2.animation.curAnim.curFrame = 0;
		}

		if (health > maxHealth)
			health = maxHealth;

		updateIconsScale(elapsed);
		updateIconsPosition();

		if (FlxG.keys.anyJustPressed(debugKeysCharacter) && !endingSong && !inCutscene) {
			canResync = false;
			persistentUpdate = false;
			paused = true;
			if(FlxG.sound.music != null) FlxG.sound.music.stop();
			if (vocals != null) vocals.stop();
			if (opponentVocals != null) opponentVocals.stop();
			PlayStateExtraVocals.stopAll(extraVocals);
			#if DISCORD_ALLOWED DiscordClient.resetClientID(); #end
			FlxG.switchState(new CharacterEditorState(SONG.player2));
		}

		if (startedCountdown && !paused)
		{
			debug.FrameProfiler.beginAudio();
			Conductor.songPosition += elapsed * 1000 * playbackRate;
			if (!ffmpegMode)
			{
				if (Conductor.songPosition > Conductor.offset)
				{
					Conductor.songPosition = backend.SongClock.synchronize(Conductor.songPosition - elapsed * 1000 * playbackRate,
						elapsed, playbackRate, FlxG.sound.music.time + Conductor.offset);
				}
				if (Conductor.songPosition < 200 && Math.abs(vocals.time - FlxG.sound.music.time) >= 20) setVocalsTime(FlxG.sound.music.time);

				// Global stem volume overrides (Options -> Gameplay Settings) stay authoritative while the
				// chart plays: stages, events and scripts writing the stem volumes cannot defeat them.
				if (!endingSong && !inCutscene && !transitioning && !heyStopTrying && finishTimer == null)
					PlayStatePlayback.enforceStemVolumes(this);
			}
			debug.FrameProfiler.endAudio();
		}

		if (startingSong)
		{
			if (startedCountdown && Conductor.songPosition >= 0)
				startSong();
			else if(!startedCountdown)
				Conductor.songPosition = -Conductor.crochet * 5;
		}
		else
		{
			if (!paused)
			{
				if(updateTime)
				{
					songPercent = (Conductor.songPosition - ClientPrefs.noteOffset) / songLength;

					if (Conductor.songPosition - lastUpdateTime >= 1.0)
					{
						lastUpdateTime = Conductor.songPosition;
						if (ClientPrefs.timeBarType != 'Song Name')
						{
							timeTxt.text = ClientPrefs.timeBarType.contains('Time Left') ? CoolUtil.getSongDuration(Conductor.songPosition, songLength) : CoolUtil.formatTime(Conductor.songPosition)
							+ (ClientPrefs.timeBarType.contains('Modern Time') ? ' / ' + CoolUtil.formatTime(songLength) : '');

							if (ClientPrefs.timeBarType == 'Song Name + Time')
								timeTxt.text = SONG.song + ' (' + CoolUtil.formatTime(Conductor.songPosition) + ' / ' + CoolUtil.formatTime(songLength) + ')';
						}

						if (cpuControlled && ClientPrefs.timeBarType != 'Song Name' && ClientPrefs.botWatermark) timeTxt.text += ' (Bot)';
					}
				}
				if(ffmpegMode) {
					if(!endingSong && Conductor.songPosition >= FlxG.sound.music.length - 20) {
						finishSong();
						endSong();
					}
				}
			}
		}

		if (camZooming)
		{
			camBopFactor = FlxMath.lerp(0, camBopFactor, CoolUtil.boundTo(1 - (elapsed * 3.125 * camZoomingDecay * playbackRate), 0, 1));

			FlxG.camera.zoom = defaultCamZoom + camBopFactor;
			camHUD.zoom = FlxMath.lerp(1, camHUD.zoom, CoolUtil.boundTo(1 - (elapsed * 3.125 * camZoomingDecay * playbackRate), 0, 1));
		}

		// RESET = Quick Game Over Screen
		if (!ClientPrefs.noReset && controls.RESET && canReset && !inCutscene && startedCountdown && !endingSong && !heyStopTrying)
		{
			doDeathCheck(true);
			trace("RESET = True");
		}
		if (health <= 0) doDeathCheck();

		skippedCount = 0;

		final spawnHotspot = debug.profiler.HotspotProfiler.begin("PlayState: spawn notes");
		spawnNotes();
		debug.profiler.HotspotProfiler.end(spawnHotspot);

		if (generatedMusic)
		{
			if(!inCutscene)
			{
				if(!cpuControlled) {
					final inputHotspot = debug.profiler.HotspotProfiler.begin("PlayState: note input");
					handleKeyInput();
					debug.profiler.HotspotProfiler.end(inputHotspot);
				}
				else if (songCharacterVisuals) playerDance();

				final notesHotspot = debug.profiler.HotspotProfiler.begin("PlayState: note update and sort");
				amountOfRenderedNotes = 0;
				notes.forEach(updateNote);
				// #88: cached comparators — FlxTypedGroup.sort() binds a new closure per call.
				PlayStateNoteHelpers.sortNoteGroup(notes);
				sustainNotes.forEach(updateNote);
				PlayStateNoteHelpers.sortNoteGroup(sustainNotes);
				// Notes are positioned by followStrum above; the modchart
				// offsets them from there (multiplicative angle/alpha/scale).
				PlayStateModchart.updateNotes(this);
				debug.profiler.HotspotProfiler.end(notesHotspot);
			}

			final destroyHotspot = debug.profiler.HotspotProfiler.begin("PlayState: destroy notes");
			destroyNotes();
			debug.profiler.HotspotProfiler.end(destroyHotspot);

			while(eventNotes.length > 0 && eventNotes[eventIndex] != null && Conductor.songPosition > eventNotes[eventIndex].strumTime) {
				var value1:String = '';
				if(eventNotes[eventIndex].value1 != null)
					value1 = eventNotes[eventIndex].value1;

				var value2:String = '';
				if(eventNotes[eventIndex].value2 != null)
					value2 = eventNotes[eventIndex].value2;

				triggerEventNote(eventNotes[eventIndex].event, value1, value2, eventNotes[eventIndex].strumTime);
				eventIndex++;
			}
		}

		#if debug
		if(!endingSong && !startingSong) {
			if (FlxG.keys.justPressed.ONE) {
				KillNotes();
				FlxG.sound.music.onComplete();
			}
			if(FlxG.keys.justPressed.TWO) { //Go 10 seconds into the future :O
				setSongTime(Conductor.songPosition + 10000);
				clearNotesBefore(Conductor.songPosition);
			}
			if(FlxG.keys.justPressed.THREE) { //Go 10 seconds back into the past :O
				setSongTime(Conductor.songPosition - 10000);
				clearNotesBefore(Conductor.songPosition);
			}
		}
		#end

		if ((trollingMode || SONG.song.toLowerCase() == 'anti-cheat-song') && startedCountdown && canPause && !endingSong) {
			if (FlxG.sound.music.length - Conductor.songPosition <= endingTimeLimit) {
				KillNotes(); //kill any existing notes
				FlxG.sound.music.time = 0;
				if (SONG.needsVoices) setVocalsTime(0);
				lastUpdateTime = 0.0;
				Conductor.songPosition = 0;
				notesAddedCount = eventIndex = 0;

				if (SONG.song.toLowerCase() != 'anti-cheat-song')
				{
						var noteIndex:Int = 0;
						while (unspawnNotes.length > 0 && unspawnNotes[noteIndex] != null)
						{
							unspawnNotes[noteIndex].wasHit = false;
							noteIndex++;
						}
				}
				if (canResync) resyncVocals();
				SONG.song.toLowerCase() != 'anti-cheat-song' ? loopSongLol() : loopCallback(0);
			}
		}

		if (ClientPrefs.showRendered)
		{
			if (!ffmpegMode) renderedTxt.text = 'Rendered/Skipped: ${formatNumber(amountOfRenderedNotes)}/${formatNumber(skippedCount)}/${formatNumber(maxRenderedNotes)}/${formatNumber(maxSkipped)}';
			else renderedTxt.text = 'Rendered Notes: ${formatNumber(amountOfRenderedNotes)}/${formatNumber(maxRenderedNotes)}/${formatNumber(notes.members.length + sustainNotes.members.length)}';
		}

		// #88: same reasoning as onUpdate — three boxed values plus an array per frame
		// that nobody reads when no script is attached.
		if (hasActiveScripts())
		{
			setOnLuas('cameraX', camFollowPos.x);
			setOnLuas('cameraY', camFollowPos.y);
			setOnLuas('botPlay', cpuControlled);
			callOnLuas('onUpdatePost', [elapsed]);
		}

		// Indexed loop: `for (i in shaderUpdates)` allocated an Array
		// iterator on every frame for as long as any shader effect is alive.
		var shaderUpdateIndex:Int = 0;
		while (shaderUpdateIndex < shaderUpdates.length)
		{
			shaderUpdates[shaderUpdateIndex](elapsed);
			shaderUpdateIndex++;
		}

		if (ffmpegMode)
		{
			if (!ClientPrefs.oldFFmpegMode) pipeFrame();
			else
			{
				var filename = CoolUtil.zeroFill(frameCaptured, 7);
				final songFolder:String = RenderPaths.joinPath(renderPath, Paths.formatToSongPath(SONG.song));
				try {
					capture.save(songFolder, filename);
				}
				catch (e) //If it catches an error, try capturing the frame again. If it still catches an error, skip the frame
				{
					try {
						capture.save(songFolder, filename);
					}
					catch (e) {}
				}
			}
			if (ClientPrefs.renderGCRate > 0 && (frameCaptured / targetFPS) % ClientPrefs.renderGCRate == 0)
			{
				debug.FrameProfiler.beginGC(true);
				System.gc();
				debug.FrameProfiler.endGC();
			}
			frameCaptured++;
		}
	}

	// Health icon updaters
	// This variable tracks the reset time for the Dave & Bambi/Strident Crisis icons.
	var iconSizeResetTime:Float = 0;
	public dynamic function updateIconsScale(elapsed:Float)
	{
		PlayStateCamera.updateIconsScale(this, elapsed);
	}

	var percent:Float = 0;
	var center:Float = 0;
	public dynamic function updateIconsPosition()
	{
		PlayStateCamera.updateIconsPosition(this);
	}

	function openPauseMenu()
	{
		persistentUpdate = false;
		persistentDraw = true;
		paused = true;

		if(FlxG.sound.music != null) {
			FlxG.sound.music.pause();
			pauseVocals();
		}
		openSubState(new PauseSubState());

		#if DISCORD_ALLOWED
		if(autoUpdateRPC) DiscordClient.changePresence(detailsPausedText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter());
		#end
	}

	function openChartEditor()
	{
		canResync = false;
		persistentUpdate = false;
		paused = true;
		if(FlxG.sound.music != null) FlxG.sound.music.stop();
		chartingMode = true;
		#if DISCORD_ALLOWED
		DiscordClient.changePresence("Chart Editor", null, null, true);
		DiscordClient.resetClientID();
		#end
		FlxG.switchState(new ChartingState());
	}

	public function loopCallback(startingPoint:Float = 0)
	{
		PlayStatePlayback.loopCallback(this, startingPoint);
	}

	public var isDead:Bool = false; //Don't mess with this on Lua!!!
	public var gameOverTimer:FlxTimer;
	function doDeathCheck(?skipHealthCheck:Bool = false) {
		if ((skipHealthCheck || health <= 0) && !practiceMode && !isDead)
		{
			var ret:Dynamic = callOnLuas('onGameOver', null, false);
			stagesFunc(function(stage:BaseStage) stage.onGameOver());
			#if (LUA_ALLOWED || PYTHON_ALLOWED)
			if(ret != FunkinLua.Function_Stop) {
				boyfriend.stunned = true;
				deathCounter++;
				if (PlayerStats.canTrackGameplay(cpuControlled, practiceMode, ffmpegMode, chartingMode, trollingMode))
					PlayerStats.recordDeath();

				canResync = false;
				paused = true;

				vocals.stop();
				opponentVocals.stop();
				PlayStateExtraVocals.stopAll(extraVocals);
				FlxG.sound.music.stop();

				persistentUpdate = false;
				persistentDraw = false;
				FlxTimer.globalManager.clear();
				FlxTween.globalManager.clear();
				#if (LUA_ALLOWED || PYTHON_ALLOWED)
				modchartTimers.clear();
				modchartTweens.clear();
				#end
				FlxG.camera.filters = [];

				if(GameOverSubstate.deathDelay > 0)
				{
					gameOverTimer = new FlxTimer().start(GameOverSubstate.deathDelay, function(_)
					{
						vocals.stop();
						opponentVocals.stop();
						PlayStateExtraVocals.stopAll(extraVocals);
						FlxG.sound.music.stop();
						openSubState(new GameOverSubstate(boyfriend, PlayState.instance));
						gameOverTimer = null;
					});
				}
				else
				{
					vocals.stop();
					opponentVocals.stop();
					PlayStateExtraVocals.stopAll(extraVocals);
					FlxG.sound.music.stop();
					openSubState(new GameOverSubstate(boyfriend, PlayState.instance));
				}

				#if DISCORD_ALLOWED
				// Game Over doesn't get his its variable because it's only used here
				if(autoUpdateRPC) DiscordClient.changePresence("Game Over - " + detailsText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter());
				#end
				isDead = true;
				return true;
			}
			#else
			boyfriend.stunned = true;
			deathCounter++;
			if (PlayerStats.canTrackGameplay(cpuControlled, practiceMode, ffmpegMode, chartingMode, trollingMode))
				PlayerStats.recordDeath();

			canResync = false;
			paused = true;

			vocals.stop();
			opponentVocals.stop();
			PlayStateExtraVocals.stopAll(extraVocals);
			FlxG.sound.music.stop();

			persistentUpdate = false;
			persistentDraw = false;
			FlxTimer.globalManager.clear();
			FlxTween.globalManager.clear();
			FlxG.camera.filters = [];

			if(GameOverSubstate.deathDelay > 0)
			{
				gameOverTimer = new FlxTimer().start(GameOverSubstate.deathDelay, function(_)
				{
					vocals.stop();
					opponentVocals.stop();
					PlayStateExtraVocals.stopAll(extraVocals);
					FlxG.sound.music.stop();
					openSubState(new GameOverSubstate(boyfriend, PlayState.instance));
					gameOverTimer = null;
				});
			}
			else
			{
				vocals.stop();
				opponentVocals.stop();
				PlayStateExtraVocals.stopAll(extraVocals);
				FlxG.sound.music.stop();
				openSubState(new GameOverSubstate(boyfriend, PlayState.instance));
			}

			#if DISCORD_ALLOWED
			if(autoUpdateRPC) DiscordClient.changePresence("Game Over - " + detailsText, SONG.song + " (" + storyDifficultyText + ")", iconP2.getCharacter());
			#end
			isDead = true;
			return true;
			#end
		}
		return false;
	}

	public function getControl(key:String) {
		var pressed:Bool = Reflect.getProperty(controls, key);
		//trace('Control result: ' + pressed);
		return pressed;
	}

	public function triggerEventNote(eventName:String, value1:String, value2:String, strumTime:Float) {
		PlayStateEvents.triggerEventNote(this, eventName, value1, value2, strumTime);
	}

	function sendWindowsNotification(title:String, desc:String, isEvent:Bool = false) {
		PlayStateEvents.sendWindowsNotification(this, title, desc, isEvent);
	}

	public function moveCameraSection():Void {
		PlayStateCamera.moveCameraSection(this);
	}

	var cameraTwn:FlxTween;
	public function moveCamera(focus:String = "bf")
	{
		PlayStateCamera.moveCamera(this, focus);
	}

	function snapCamFollowToPos(x:Float, y:Float) {
		PlayStateCamera.snapCamFollowToPos(this, x, y);
	}

	public function unpauseVocals()
	{
		PlayStatePlayback.unpauseVocals(this);
	}
	public function pauseVocals()
	{
		PlayStatePlayback.pauseVocals(this);
	}
	public function setVocalsTime(time:Float)
	{
		PlayStatePlayback.setVocalsTime(this, time);
	}

	public function finishSong(?ignoreNoteOffset:Bool = false):Void
	{
		PlayStatePlayback.finishSong(this, ignoreNoteOffset);
	}

	public function loopSongLol()
	{
		PlayStatePlayback.loopSongLol(this);
	}

	function calculateTrollModeStuff(pb:Float):Float {
		return PlayStatePlayback.calculateTrollModeStuff(this, pb);
	}

	function calculateResetTime():Float {
		return PlayStatePlayback.calculateResetTime(this);
	}

	public var transitioning = false;
	public function endSong():Void
	{
		// Memory profile: the chart's spawn queue is done with, so this is the
		// first safe point to hand unused assets back before results/menus.
		backend.LowMemory.onSongEnd();
		PlayStatePlayback.endSong(this);
		PlayStateHaptics.cancel();
	}

	public function KillNotes() {
		PlayStateNoteHelpers.KillNotes(this);
	}

	public function restartSong(noTrans:Bool = true)
	{
		PlayStatePlayback.restartSong(this, noTrans);
	}

	public var totalPlayed:Int = 0;
	public var totalNotesHit:Float = 0.0;
	public var totalNotes:Float = 0;
	public var showComboNum:Bool = true;
	public var showRating:Bool = true;

	// Stores Ratings and Combo Sprites in a group
	public var popUpGroup:FlxTypedSpriteGroup<Popup>;

	/** Pool for the Early/Late labels that ride along with those ratings. */
	public var timingGroup:FlxTypedSpriteGroup<TimingPopup>;
	var timingPopup:TimingPopup = null;
	/** Image key per timing (`early` / `late`) for the active ratings folder, or `null`. */
	public var timingAssets:Map<String, Null<String>> = [];
	/** `HitTiming.EARLY`, `LATE` or `NONE` for the note last judged. */
	public var hitTiming:String = HitTiming.NONE;
	/** Signed hit difference in ms (`+` early, `-` late), before `noteDiff` takes its absolute value. */
	public var noteTimingDiff:Float = 0.0;

	private function cachePopUpScore()
	{
		PlayStateRating.cachePopUpScore(this);
	}

	var rating:Popup = null;
	var numScore:Popup = null;
	var daRating:Rating = null;
	var noteDiff = 0.0;

	function judgeNote(note:Note = null, ?miss:Bool = false)
	{
		PlayStateRating.judgeNote(this, note, miss);
	}

	var separatedScore:Array<Dynamic> = [];
	private function popUpScore(note:Note = null, ?miss:Bool = false):Void
	{
		PlayStateRating.popUpScore(this, note, miss);
	}

	private function onKeyPress(event:KeyboardEvent):Void
	{
		PlayStateInput.onKeyPress(this, event);
	}

	public var strumsBlocked:Array<Bool> = [];
	private function keyPressed(key:Int):Void
	{
		PlayStateInput.keyPressed(this, key);
	}

	function sortHitNotes(a:Dynamic, b:Dynamic):Int
	{
		return PlayStateInput.sortHitNotes(a, b);
	}

	private function onKeyRelease(event:KeyboardEvent):Void
	{
		PlayStateInput.onKeyRelease(this, event);
	}

	#if android
	private function onHardwareKey(keyCode:Int, down:Bool):Void
	{
		PlayStateHardwareInput.onHardwareKey(this, keyCode, down);
	}
	#end

	private function keyReleased(key:Int)
	{
		PlayStateInput.keyReleased(this, key);
	}

	public function getKeyFromEvent(key:FlxKey):Int
	{
		return PlayStateInput.getKeyFromEvent(this, key);
	}

	// Hold notes
	private function handleKeyInput():Void
	{
		PlayStateInput.handleKeyInput(this);
	}

	public function parseKeys(ret:Array<Bool>, ?suffix:String = ''):Void
	{
		PlayStateInput.parseKeys(this, ret, suffix);
	}

	function noteMiss(daNote:Note = null, daNoteAlt:PreloadedChartNote = null):Void { //You didn't hit the key and let it go offscreen, also used by Hurt Notes
		if (daNote != null)
		{
			PlayStateNotes.noteMiss(this, daNote, daNoteAlt);
		}
	}

	function noteMissPress(direction:Int = 1):Void //You pressed a key when there was no notes to press for this key
	{
		PlayStateNotes.noteMissPress(this, direction);
	}

	//This function handles note spawning.
	var NOTE_SPAWN_TIME:Float = 0;
	var targetNote:PreloadedChartNote = null;
	var spawnedNote:Note;
	function spawnNotes()
	{
		PlayStateNotes.spawnNotes(this);
	}

	function updateNote(daNote:Note):Void
	{
		PlayStateNotes.updateNote(this, daNote);
	}

	var oppTrigger:Bool = false;
	var doGf:Bool = false;
	var playerChar = null;
	var canPlay = true;
	var holdAnim:String = '';
	var animToPlay:String = 'singLEFT';
	var animCheck:String = 'hey';
	function goodNoteHit(note:Note, noteAlt:PreloadedChartNote = null):Void
	{
		PlayStateNotes.goodNoteHit(this, note, noteAlt);
	}

	var oppChar = null;
	var gfTrigger:Bool = false;
	function opponentNoteHit(daNote:Note, noteAlt:PreloadedChartNote = null):Void
	{
		PlayStateNotes.opponentNoteHit(this, daNote, noteAlt);
	}

	public function invalidateNote(note:Note):Void {
		PlayStateNoteHelpers.invalidateNote(this, note);
	}

	var noteKill:Note = null;
	public function destroyNotes():Void
	{
		PlayStateNoteHelpers.destroyNotes(this);
	}

	public function spawnHoldSplashOnNote(note:Note, ?isDad:Bool = false) {
		PlayStateNoteHelpers.spawnHoldSplashOnNote(this, note, isDad);
	}

	public function spawnHoldSplash(note:Note) {
		PlayStateNoteHelpers.spawnHoldSplash(this, note);
	}

	public function spawnNoteSplashOnNote(isDad:Bool, note:Note) {
		PlayStateNoteHelpers.spawnNoteSplashOnNote(this, isDad, note);
	}

	public function spawnNoteSplash(x:Float, y:Float, data:Int, ?note:Note = null) {
		PlayStateNoteHelpers.spawnNoteSplash(this, x, y, data, note);
	}

	override function destroy() {
		#if android
		android.platform.AndroidGamepad.onDisconnected.remove(onControllerDisconnected);
		#else
		FlxG.gamepads.deviceDisconnected.remove(onControllerDisconnected);
		#end
		// A benchmark that is exited any way other than its own results screen
		// (pause -> exit, crash, restart) must not strand the session with mods off.
		backend.Benchmark.exitRun();
		PlayerStats.flushIfDirty();
		if (adaptivePerformance != null)
		{
			adaptivePerformance.destroy();
			adaptivePerformance = null;
		}
		backend.Metronome.stop();
		PlayStateModchart.reset(this);

		// Filters and chainable effects are owned by the script API, not by the
		// sprites they wrap: drop the bookkeeping so a new song cannot resurrect
		// a stale filter name or hand a freed FlxEffectSprite back to a script.
		backend.ScreenFilters.reset();
		backend.ChainableEffects.reset();

		#if android
		PlayStateAndroidMedia.stop(this);
		#end

		#if LUA_ALLOWED
		for (lua in luaArray) {
			lua.call('onDestroy', []);
			lua.stop();
		}
		luaArray = [];
		FunkinLua.customFunctions.clear();
		FunkinLua.registeredFunctions.clear();
		#end

		#if PYTHON_ALLOWED
		for (python in pythonArray) {
			python.call('onDestroy', []);
			python.stop();
		}
		pythonArray = [];
		PythonScript.customFunctions.clear();
		PythonScript.registeredFunctions.clear();
		#end

		#if HSCRIPT_ALLOWED
		for (hx in hscriptArray) {
			hx.call('onDestroy', []);
			hx.stop();
		}
		hscriptArray = [];
		HScript.customFunctions.clear();
		HScript.registeredFunctions.clear();
		#end

		// The onDestroy hooks above were the last thing that could report.
		LuaDiagnostics.endSession();

		if (camFollow != null) camFollow.put();

		// Drop the stage-dim quad before the state's own members are destroyed.
		PlayStateAccessibility.clear(this);
		PlayStateStageDim.clear(this);
		PlayStateLaneUnderlay.clear(this);
		PlayStateResume.cancel(this);

		// Extra vocal stems are owned by this state (unlike the mains, which
		// Flixel retires); unregister and free them so they cannot leak into
		// the next song's FlxG.sound.list.
		PlayStateExtraVocals.dispose(extraVocals);

		stagesFunc(function(stage:BaseStage) stage.destroy());

		if(!ClientPrefs.controllerMode)
		{
			FlxG.stage.removeEventListener(KeyboardEvent.KEY_DOWN, onKeyPress);
			FlxG.stage.removeEventListener(KeyboardEvent.KEY_UP, onKeyRelease);
		}

		#if android
		if (hardwareKeyHandler != null)
		{
			AndroidHardwareInput.onKey.remove(hardwareKeyHandler);
			hardwareKeyHandler = null;
		}
		PlayStateHardwareInput.release(this);
		#end
		FlxG.animationTimeScale = 1;
		if (FlxG.sound.music != null) FlxG.sound.music.pitch = 1;
		#if cpp
		cpp.vm.Gc.enable(true);
		#end
		KillNotes();
		unspawnNotes = [];
		eventNotes = [];
		MusicBeatState.windowNamePrefix = Assets.getText(Paths.txt("windowTitleBase", "preload"));
		if(ffmpegMode) {
			if (FlxG.fixedTimestep) {
				FlxG.fixedTimestep = false;
				FlxG.animationTimeScale = 1;
			}
			if(unlockFPS) {
				FlxG.drawFramerate = ClientPrefs.framerate;
				FlxG.updateFramerate = ClientPrefs.framerate;
			}
		}

		Paths.clearSkinCaches();
		Note.globalRgbShaders = [];
		backend.NoteTypesConfig.clearNoteTypesData();

		PlayStateHaptics.cancel();
		super.destroy();

		final exitPolicy = backend.LowMemory.policy();
		if (experimentalMemorySession || exitPolicy.skipSongPreload)
		{
			// playMusic marks music persistent. Only release the Sound this
			// song started: a menu may already have replaced it during endSong.
			if (songMusicSound != null && FlxG.sound.music != null
				&& @:privateAccess FlxG.sound.music._sound == songMusicSound)
			{
				FlxG.sound.music.destroy();
				FlxG.sound.music = null;
			}
			if (instance == this) instance = null;
		}
		songMusicSound = null;

		// Finish retiring this song's experimental assets even if a script
		// switched to Low/Off while it was playing. Otherwise those streams and
		// atlases can remain cached indefinitely after the profile is disabled.
		// Externally retained streams remain valid until their owners release them.
		if (experimentalMemorySession && !exitPolicy.releaseOnPlayStateExit)
			backend.LowMemory.trim(true);
		else
			backend.LowMemory.onPlayStateExit();
	}

	override function stepHit()
	{
		super.stepHit();

		if (tankmanAscend) PlayStateCamera.tankmanStep(this);

		// Guard rhythmic script dispatch: avoids redundant method calls and boxing
		// when no Lua/Python/HScript scripts are active during gameplay.
		if (hasActiveScripts())
		{
			setOnScripts('curStep', curStep);
			callOnLuas('onStepHit');
		}
	}

	var lastBeatHit:Int = -1;
	var lastMetronomeBeat:Int = -1;
	var metronomeResumeTime:Null<Float> = null;
	var twisted = false;

	override function beatHit()
	{
		// Keep the practice tick ahead of stage/script beat callbacks.
		PlayStateMetronome.beatHit(this);
		PlayStateAccessibility.beatHit(this);
		super.beatHit();

		if (lastBeatHit == curBeat) return;

		if (curBeat % 32 == 0 && randomSpeedThing)
		{
			var randomSpeed = FlxMath.roundDecimal(FlxG.random.float(minSpeed, maxSpeed), 2);
			lerpSongSpeed(randomSpeed, 1);
		}
		if (camZooming && !endingSong && !startingSong && camHUD.zoom < 1.35 && usingBopIntervalEvent
			&& ClientPrefs.camZooms && !adaptiveCameraZoomsDisabled && !ClientPrefs.reducedMotion && (curBeat % camBopInterval == 0))
		{
			camBopFactor += 0.015 * camBopIntensity * backend.CameraEffects.multiplier();
			camHUD.zoom += 0.03 * camBopIntensity * backend.CameraEffects.multiplier();
		} /// WOOO YOU CAN NOW MAKE IT AWESOME

		if (camTwist && curBeat % gfSpeed == 0)
		{
			doTwist();
		}

		if (iconP1.visible || iconP2.visible)
			bopIcons();

		if (songCharacterVisuals) characterBopper(curBeat);
		lastBeatHit = curBeat;

		// Guard beat script dispatch: avoid redundant method dispatch when no scripts exist
		if (hasActiveScripts())
		{
			setOnScripts('curBeat', curBeat);
			callOnLuas('onBeatHit');
		}
	}
	public function characterBopper(beat:Int):Void
	{
		PlayStateCamera.characterBopper(this, beat);
	}

	public function playerDance():Void
	{
		PlayStateCamera.playerDance(this);
	}

	public function doTwist()
	{
		PlayStateCamera.doTwist(this);
	}

	var usingBopIntervalEvent = false;
	override function sectionHit()
	{
		super.sectionHit();

		if (SONG.notes[curSection] != null)
		{
			if (generatedMusic && !endingSong && !isCameraOnForcedPos)
			{
				moveCameraSection();
			}

			if (ClientPrefs.timeBarStyle == 'Leather Engine') timeBar.color = SONG.notes[curSection].mustHitSection ? FlxColor.fromRGB(boyfriend.healthColorArray[0], boyfriend.healthColorArray[1], boyfriend.healthColorArray[2]) : FlxColor.fromRGB(dad.healthColorArray[0], dad.healthColorArray[1], dad.healthColorArray[2]);

			if (SONG.notes[curSection].changeBPM)
			{
				Conductor.changeBPM(SONG.notes[curSection].bpm);
				SustainSplash.startCrochet = Conductor.stepCrochet;
				SustainSplash.frameRate = Math.floor(24 / 100 * Conductor.bpm);
				if (hasActiveScripts())
				{
					setOnLuas('curBpm', Conductor.bpm);
					setOnLuas('crochet', Conductor.crochet);
					setOnLuas('stepCrochet', Conductor.stepCrochet);
				}
				if (Conductor.bpm >= 500) singDurMult = gfSpeed;
				else singDurMult = 1;
			}
			if (hasActiveScripts())
			{
				setOnLuas('mustHitSection', SONG.notes[curSection].mustHitSection);
				setOnLuas('altAnim', SONG.notes[curSection].altAnim);
				setOnLuas('gfSection', SONG.notes[curSection].gfSection);
			}
			if (camZooming && !endingSong && !startingSong && camHUD.zoom < 1.35 && !usingBopIntervalEvent
				&& ClientPrefs.camZooms && !adaptiveCameraZoomsDisabled && !ClientPrefs.reducedMotion)
			{
				camBopFactor += 0.015 * camBopIntensity * backend.CameraEffects.multiplier();
				camHUD.zoom += 0.03 * camBopIntensity * backend.CameraEffects.multiplier();
			}
		}

		if (hasActiveScripts())
		{
			setOnLuas('curSection', curSection);
			callOnLuas('onSectionHit');
		}
	}

	public function bopIcons(?bopBF:Bool = false)
	{
		PlayStateCamera.bopIcons(this, bopBF);
	}

	#if LUA_ALLOWED
	public function startLuasOnFolder(luaFile:String)
	{
		for (script in luaArray)
		{
			if(script.scriptName == luaFile) return false;
		}

		#if MODS_ALLOWED
		var luaToLoad:String = Paths.modFolders(luaFile);
		if(FileSystem.exists(luaToLoad))
		{
			new FunkinLua(luaToLoad);
			return true;
		}
		else
		{
			luaToLoad = Paths.getPreloadPath(luaFile);
			if(FileSystem.exists(luaToLoad))
			{
				new FunkinLua(luaToLoad);
				return true;
			}
		}
		#elseif sys
		var luaToLoad:String = Paths.getPreloadPath(luaFile);
		if(OpenFlAssets.exists(luaToLoad))
		{
			new FunkinLua(luaToLoad);
			return true;
		}
		#end
		// Most stages, note types and events have no script, so this is only
		// worth a line when someone is tracing the lookups.
		LuaDiagnostics.lookupMiss(luaFile, Paths.getPreloadPath(luaFile), #if MODS_ALLOWED true #else false #end);
		return false;
	}
	#end

	/** Shows a Lua diagnostics message in the script debug overlay (already printed, so no console echo). */
	function luaDiagOverlay(text:String, level:LuaDiagLevel):Void
	{
		addTextToDebug(text, level == ERROR ? FlxColor.RED : (level == WARNING ? FlxColor.YELLOW : FlxColor.WHITE), false);
	}

	#if PYTHON_ALLOWED
	public function startPythonScriptOnFolder(pyFile:String)
	{
		for (script in pythonArray)
		{
			if(script.scriptName == pyFile) return false;
		}

		#if MODS_ALLOWED
		var pyToLoad:String = Paths.modFolders(pyFile);
		if(FileSystem.exists(pyToLoad))
		{
			new PythonScript(pyToLoad);
			return true;
		}
		else
		{
			pyToLoad = Paths.getPreloadPath(pyFile);
			if(FileSystem.exists(pyToLoad))
			{
				new PythonScript(pyToLoad);
				return true;
			}
		}
		#elseif sys
		var pyToLoad:String = Paths.getPreloadPath(pyFile);
		if(OpenFlAssets.exists(pyToLoad))
		{
			new PythonScript(pyToLoad);
			return true;
		}
		#end
		return false;
	}
	#end

	#if HSCRIPT_ALLOWED
	/**
	 * Load a standalone HScript mod by mod-relative path. The extension is
	 * optional: `stages/farm` tries `farm.hx` first, then `farm.hscript`,
	 * in each case through the usual mod folders, then `assets/preload`.
	 */
	public function startHScriptOnFolder(hxFile:String)
	{
		var candidates:Array<String> = HScript.isHScriptFile(hxFile) ? [hxFile] : [hxFile + '.hx', hxFile + '.hscript'];
		for (candidate in candidates)
		{
			var resolved:String = null;
			#if MODS_ALLOWED
			var modPath:String = Paths.modFolders(candidate);
			if(FileSystem.exists(modPath))
			{
				resolved = modPath;
			}
			else
			{
				var preloadPath:String = Paths.getPreloadPath(candidate);
				if(FileSystem.exists(preloadPath)) resolved = preloadPath;
			}
			#elseif sys
			var preloadPath:String = Paths.getPreloadPath(candidate);
			if(OpenFlAssets.exists(preloadPath)) resolved = preloadPath;
			#end

			if(resolved != null)
			{
				for (script in hscriptArray)
				{
					if(script.scriptName == resolved) return false;
				}
				HScript.fromFile(resolved);
				return true;
			}
		}
		return false;
	}

	/** Stop and unload a running standalone HScript mod (extension optional). */
	public function removeHScript(hxFile:String)
	{
		if(hxFile == null) return false;
		var candidates:Array<String> = HScript.isHScriptFile(hxFile) ? [hxFile] : [hxFile + '.hx', hxFile + '.hscript', hxFile];
		for (candidate in candidates)
		{
			var resolved:String = candidate;
			#if MODS_ALLOWED
			if(FileSystem.exists(Paths.modFolders(candidate))) resolved = Paths.modFolders(candidate);
			else if(FileSystem.exists(Paths.getPreloadPath(candidate))) resolved = Paths.getPreloadPath(candidate);
			#end
			for (script in hscriptArray)
			{
				if(script.scriptName == resolved || script.scriptName == candidate)
				{
					script.call('onDestroy', []);
					hscriptArray.remove(script);
					script.stop();
					return true;
				}
			}
		}
		return false;
	}
	#end

	/**
	 * Dispatch a callback to every Lua, Python AND standalone HScript script
	 * (in that order). Returns the last non-`Function_Continue` value
	 * returned by any script.
	 */
	public function callOnScripts(event:String, args:Array<Dynamic> = null, ignoreStops = true, exclusions:Array<String> = null, excludeValues:Array<Dynamic> = null):Dynamic {
		#if LUA_ALLOWED
		var returnVal = FunkinLua.Function_Continue;
		#elseif PYTHON_ALLOWED
		var returnVal = PythonScript.Function_Continue;
		#elseif HSCRIPT_ALLOWED
		var returnVal = HScript.Function_Continue;
		#else
		var returnVal:Dynamic = null;
		#end
		if(args == null) args = [];
		if(exclusions == null) exclusions = [];
		if(excludeValues == null) excludeValues = [];

		var stopAll:Bool = false;

		#if LUA_ALLOWED
		for (script in luaArray) {
			if(stopAll) break;
			if(exclusions.contains(script.scriptName))
				continue;

			final hotspot = debug.profiler.HotspotProfiler.begin(debug.FrameProfiler.enabled ? "Lua: " + script.scriptName + " / " + event : "");
			final myValue = script.call(event, args);
			debug.profiler.HotspotProfiler.end(hotspot);
			if(myValue == FunkinLua.Function_StopLua && !ignoreStops) {
				stopAll = true;
				break;
			}

			if(myValue != null && myValue != FunkinLua.Function_Continue) {
				returnVal = myValue;
			}
		}
		#end

		#if PYTHON_ALLOWED
		for (script in pythonArray) {
			if(stopAll) break;
			if(exclusions.contains(script.scriptName))
				continue;

			final hotspot = debug.profiler.HotspotProfiler.begin(debug.FrameProfiler.enabled ? "Python: " + script.scriptName + " / " + event : "");
			final myValue = script.call(event, args);
			debug.profiler.HotspotProfiler.end(hotspot);
			if(myValue == PythonScript.Function_StopAll && !ignoreStops) {
				stopAll = true;
				break;
			}

			if(myValue != null && myValue != PythonScript.Function_Continue) {
				returnVal = myValue;
			}
		}
		#end

		#if HSCRIPT_ALLOWED
		for (script in hscriptArray) {
			if(stopAll) break;
			if(exclusions.contains(script.scriptName))
				continue;

			final hotspot = debug.profiler.HotspotProfiler.begin(debug.FrameProfiler.enabled ? "HScript: " + script.scriptName + " / " + event : "");
			final myValue = script.call(event, args);
			debug.profiler.HotspotProfiler.end(hotspot);
			if(myValue == HScript.Function_StopLua && !ignoreStops) {
				stopAll = true;
				break;
			}

			if(myValue != null && myValue != HScript.Function_Continue) {
				returnVal = myValue;
			}
		}
		#end
		return returnVal;
	}

	public inline function hasActiveScripts():Bool {
		var hasScripts = false;
		#if LUA_ALLOWED
		if (luaArray.length > 0) hasScripts = true;
		#end
		#if PYTHON_ALLOWED
		if (pythonArray.length > 0) hasScripts = true;
		#end
		#if HSCRIPT_ALLOWED
		if (hscriptArray.length > 0) hasScripts = true;
		#end
		return hasScripts;
	}

	// Kept for compatibility: dispatches to Lua, Python and HScript scripts.
	public function callOnLuas(event:String, args:Array<Dynamic> = null, ignoreStops = true, exclusions:Array<String> = null, excludeValues:Array<Dynamic> = null):Dynamic {
		if (!hasActiveScripts()) return null;
		return callOnScripts(event, args, ignoreStops, exclusions, excludeValues);
	}

	public function setOnScripts(variable:String, arg:Dynamic) {
		// Short-circuit variable publishing when no scripts (Lua/Python/HScript) are active,
		// avoiding unnecessary loop overhead and method calls on high-frequency paths.
		if (!hasActiveScripts()) return;

		#if LUA_ALLOWED
		for (i in 0...luaArray.length) {
			luaArray[i].set(variable, arg);
		}
		#end

		#if PYTHON_ALLOWED
		for (i in 0...pythonArray.length) {
			pythonArray[i].set(variable, arg);
		}
		#end

		#if HSCRIPT_ALLOWED
		for (i in 0...hscriptArray.length) {
			hscriptArray[i].set(variable, arg);
		}
		#end
	}

	// Kept for compatibility: dispatches to Lua, Python and HScript scripts.
	public function setOnLuas(variable:String, arg:Dynamic) {
		setOnScripts(variable, arg);
	}

	#if HSCRIPT_ALLOWED
	/** Dispatch a callback to standalone HScript scripts only. */
	public function callOnHScript(event:String, args:Array<Dynamic> = null):Dynamic {
		var returnVal = HScript.Function_Continue;
		if(args == null) args = [];
		for (script in hscriptArray) {
			final myValue = script.call(event, args);
			if(myValue != null && myValue != HScript.Function_Continue) {
				returnVal = myValue;
			}
		}
		return returnVal;
	}

	/** Publish a variable to standalone HScript scripts only. */
	public function setOnHScript(variable:String, arg:Dynamic) {
		for (i in 0...hscriptArray.length) {
			hscriptArray[i].set(variable, arg);
		}
	}
	#end

	function StrumPlayAnim(isDad:Bool, id:Int, time:Float) {
		var spr:StrumNote = isDad ? opponentStrums.members[id] : playerStrums.members[id];

		if(spr != null) {
			spr.playAnim('confirm', true);
			spr.resetAnim = time;
		}
	}

	public var ratingName:String = '?';
	public var ratingString:String;
	public var ratingPercent:Float;
	public var ratingFC:String;
	public function RecalculateRating(badHit:Bool = false) {
		PlayStateRating.RecalculateRating(this, badHit);
	}

	#if ACHIEVEMENTS_ALLOWED
	private function checkForAchievement(achievesToCheck:Array<String> = null)
	{
		PlayStateRating.checkForAchievement(this, achievesToCheck);
	}
	#end

	var curLight:Int = -1;
	var curLightEvent:Int = -1;

	#if sys
	public static var process:Process;
	var ffmpegExists:Bool = false;
	var renderWidth:Int = 0;
	var renderHeight:Int = 0;
	#end

	private function initRender(renderPath:String = "assets/gameRenders/", ?prefixName:String = null):Void
	{
		PlayStateRender.initRender(this, renderPath, prefixName);
	}

	var img = null;
	var bytes = null;
	private function pipeFrame():Void
	{
		PlayStateRender.pipeFrame(this);
	}

	public static function stopRender():Void
	{
		PlayStateRender.stopRender();
	}
}


