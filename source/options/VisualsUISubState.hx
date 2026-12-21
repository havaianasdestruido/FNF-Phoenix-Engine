package options;

import shaders.RainShader.Light;


import backend.Controls;
import objects.Note;
import headers.Objects;
import objects.StrumNote;
import objects.Alphabet;
import objects.AlphabetFont;
import objects.AlphabetFontRenderer;
import objects.MovingCheckerboard;
import flixel.graphics.FlxGraphic;
import flixel.input.keyboard.FlxKey;

import backend.ClientPrefs;
import backend.LoadingDialLogic;
import backend.MenuMusic;
import data.Song;
import play.helpers.StageDimMath;
import play.helpers.LaneUnderlayMath;

class VisualsUISubState extends BaseOptionsMenu
{
	var noteOptionID:Int = -1;
	var notes:FlxTypedGroup<StrumNote>;
	var notesTween:Array<FlxTween> = [];
	var noteY:Float = 90;
	public function new()
	{
		title = 'Visuals and UI';
		rpcTitle = 'Visuals & UI Settings Menu'; //for Discord Rich Presence

    #if android
    var cutoutOption = new Option('Respect cut-out',
      'Checked: keep content clear of the notch/camera.\nUnchecked: Real Fullscreen, including the cut-out area. Applies immediately.',
      'respectCutout', 'bool', true);
    addOption(cutoutOption);
    cutoutOption.onChange = function() {
      ClientPrefs.applyCutoutPreference();
      ClientPrefs.saveSettings();
    };
    #end

		// for note skins
		notes = new FlxTypedGroup<StrumNote>();
		for (i in 0...Note.colArray.length)
		{
			var note:StrumNote = new StrumNote(370 + (560 / Note.colArray.length) * i, -200, i, 0);
			note.centerOffsets();
			note.centerOrigin();
			note.playAnim('static');
			notes.add(note);
		}

		var noteSkins:Array<String> = Mods.mergeAllTextsNamed('images/noteskins/list.txt');
		if(noteSkins.length > 0)
		{
			noteSkins.insert(0, 'Default'); //Default skin always comes first
			if(!noteSkins.contains(ClientPrefs.noteSkin))
				ClientPrefs.noteSkin = noteSkins[0]; //Reset to default if saved noteskin couldnt be found

			var option:Option = new Option('Note Skins:',
				"Select your prefered Note skin.",
				'noteSkin',
				'string',
				noteSkins[0],
				noteSkins);
			addOption(option);
			option.onChange = onChangeNoteSkin;
			noteOptionID = optionsArray.length - 1;
		}

		var noteSplashList:Array<String> = Mods.mergeAllTextsNamed('images/noteSplashes/list.txt');
		if (noteSplashList.length > 0)
		{
			noteSplashList.insert(0, 'Default'); //Default skin always comes first
			if (!noteSplashList.contains(ClientPrefs.splashType))
				ClientPrefs.splashType = noteSplashList[0];

			var option:Option = new Option('Note Splash Type:',
				"Which note splash would you like?",
				'splashType',
				'string',
				'Default',
				noteSplashList);
			addOption(option);
		}

		var option:Option = new Option('Note Splashes',
			"If unchecked, hitting \"Sick!\" notes won't show particles.",
			'noteSplashes',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Opponent Note Splashes',
			"If checked, opponent note hits will show particles.",
			'oppNoteSplashes',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Show NPS',
			'If checked, the game will show your current NPS.',
			'showNPS',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Show Combo',
			'If checked, the game will show your current combo.',
			'showComboInfo',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Max Splashes: ',
			"How many note splashes should be allowed on screen at the same time?\n(0 means no limit)",
			'maxSplashLimit',
			'int',
			16);

		option.minValue = 0;
		option.maxValue = 50;
		option.displayFormat = '%v Splashes';
		addOption(option);

		var option:Option = new Option('Opponent Note Alpha:',
			"How visible do you want the opponent's notes to be when Middlescroll is enabled? \n(0% = invisible, 100% = fully visible)",
			'oppNoteAlpha',
			'percent',
			0.65);
		option.scrollSpeed = 1.8;
		option.minValue = 0.0;
		option.maxValue = 1;
		option.changeValue = 0.01;
		option.decimals = 2;
		addOption(option);

		var option:Option = new Option('Sustain Body Opacity',
			'Adjusts the visibility of hold bodies without changing note heads or ends.',
			'sustainBodyAlpha', 'percent', 1);
		option.minValue = 0;
		option.maxValue = 1;
		option.changeValue = 0.05;
		option.decimals = 2;
		option.scrollSpeed = 1.2;
		addOption(option);

		// One black quad over camGame only (stage + characters), under the notes and
		// the HUD. 0% = off, which is the default, so nothing changes for players
		// who never open this menu. See play.helpers.PlayStateStageDim.
		var option:Option = new Option('Stage Dim:',
			"How dark should the stage and the characters be?\n"
			+ "Notes, strums and the HUD are never dimmed.\n"
			+ "(0% = off, 90% = as dark as it goes)",
			'stageDim',
			'percent',
			0);
		option.scrollSpeed = 1.2;
		option.minValue = StageDimMath.MIN_ALPHA;
		option.maxValue = StageDimMath.MAX_ALPHA;
		option.changeValue = StageDimMath.STEP;
		// Two decimals: the menu rounds the held value with this precision, so
		// `0` would round every 0.05 step back to 0 and the row could never move.
		option.decimals = 2;
		addOption(option);

		// One black quad on the notes camera, drawn below the notes, the strums
		// and the HUD; 0% = off, which is the default. See play.helpers.PlayStateLaneUnderlay.
		var option:Option = new Option('Lane Underlay:',
			"How dark should the strip behind your lanes be?\n"
			+ "Notes, strums and the HUD are never dimmed.\n"
			+ "(0% = off)",
			'laneUnderlayAlpha',
			'percent',
			0);
		option.scrollSpeed = 1.2;
		option.minValue = LaneUnderlayMath.MIN_ALPHA;
		option.maxValue = LaneUnderlayMath.MAX_ALPHA;
		option.changeValue = LaneUnderlayMath.STEP;
		option.decimals = 2;
		addOption(option);

		var option:Option = new Option('Hide HUD',
			'If checked, hides most HUD elements.',
			'hideHud',
			'bool',
			false);
		addOption(option);

		var option:Option = new Option("Taunt on 'GO'",
			"If checked, the characters will taunt on GO when you play.",
			'tauntOnGo',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Old Sustain Note Style',
			'If checked, sustain notes will react like how they did before 0.3.X.',
			'oldSusStyle',
			'bool',
			false);
		addOption(option);

		var option:Option = new Option('Show Rendered Notes',
			'If checked, the game will show how many notes are currently rendered on screen.',
			'showRendered',
			'bool',
			false);
		addOption(option);

		var option:Option = new Option('Botplay Watermark',
			'If checked, some texts will have a watermark if Botplay is enabled.',
			'botWatermark',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Miss Rating',
			"If unchecked, a Miss rating won't popup when you miss a note.",
			'missRating',
			'bool',
			false);
		addOption(option);

		var option:Option = new Option('Doido Miss Counter',
			'Misses pop up as red -1, -2, -3... while you keep missing.\nA successful note hit starts a fresh combo. Works without Miss Rating.',
			'doidoMisses',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Note Color Style: ',
			"How would you like your notes colored?",
			'noteColorStyle',
			'string',
			'Normal',
			['Normal', 'Quant-Based', 'Char-Based', 'Grayscale', 'Rainbow']);
		addOption(option);

		var option:Option = new Option('Enable Note Colors',
			'If unchecked, notes won\'t be able to use your currently set colors.',
			'enableColorShader',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Colorblind Note Palette:',
			'Remaps note, receptor, splash, and sustain colors to a colorblind-safe palette\nwithout overwriting your custom Note Colors.',
			'noteColorblindPreset',
			'string',
			backend.Accessibility.PRESET_NONE,
			backend.Accessibility.COLORBLIND_PRESETS);
		option.onChange = onChangeNoteAccessibility;
		addOption(option);

		var option:Option = new Option('Force Note Luminance Contrast',
			'Guarantees distinct brightness steps and crisp dark borders across all four lanes,\nso lanes stay distinguishable even in greyscale.',
			'forceLuminanceContrast',
			'bool',
			false);
		option.onChange = onChangeNoteAccessibility;
		addOption(option);

		var option:Option = new Option('Lane Glyphs',
			'Draws direction symbols (<, v, ^, >) over each note receptor during gameplay.',
			'laneGlyphs',
			'bool',
			false);
		addOption(option);

		var option:Option = new Option('High Contrast',
			'Darkens menu and HUD backdrops, boosts text outlines, and enforces a minimum\nstage dim floor during songs for clearer readability.',
			'highContrast',
			'bool',
			false);
		option.onChange = () -> applyHighContrast();
		addOption(option);

		var option:Option = new Option('Visual Beat Indicator',
			'Pulses a subtle frame along the screen edges on countdown ticks and song beats.\nRespects Reduced Motion.',
			'visualBeatIndicator',
			'bool',
			false);
		addOption(option);

		var ratingQuoteList:Array<String> = Mods.mergeAllTextsNamed('data/ratingQuotes/list.txt', '', true);
		if (ratingQuoteList.length > 0)
		{
			if (!ratingQuoteList.contains(ClientPrefs.rateNameStuff))
				ClientPrefs.rateNameStuff = ratingQuoteList[0];
			var option:Option = new Option('Rating Quotes',
				"What should the rating names display?",
				'rateNameStuff',
				'string',
				'Quotes',
				ratingQuoteList);
			addOption(option);
		}

		var option:Option = new Option('Time Bar:',
			"What should the Time Bar display?",
			'timeBarType',
			'string',
			'Time Left',
			['Time Left', 'Time Elapsed', 'Song Name', 'Modern Time', 'Song Name + Time', 'Time Left (No Bar)', 'Time Elapsed (No Bar)', 'Modern Time (No Bar)', 'Disabled']);
		addOption(option);

		var option:Option = new Option('ScoreTxt Style:',
			"How would you like your scoreTxt to look like?",
			'scoreStyle',
			'string',
			'Psych Engine',
			['Psych Engine', 'VS Impostor', 'Kade Engine', 'Forever Engine', 'TGT V4', 'Dave Engine', 'Doki Doki+', 'Leather Engine', 'JS Engine', 'Vanilla']);
		addOption(option);

		var option:Option = new Option('Time Bar Style:',
			"How would you like the Time Bar to look like?",
			'timeBarStyle',
			'string',
			'Vanilla',
			['Vanilla', 'Kade Engine', 'VS Impostor', 'TGT V4', 'Dave Engine', 'Doki Doki+', 'Leather Engine', 'JS Engine']);
		addOption(option);

		var option:Option = new Option('Health Bar Style:',
			"How would you like your Health Bar to look?",
			'healthBarStyle',
			'string',
			'Vanilla',
			['Vanilla', 'Dave Engine', 'Doki Doki+']);
		addOption(option);

		var option:Option = new Option('Watermark Style:',
			"How would you like your Watermark to look?",
			'watermarkStyle',
			'string',
			'Vanilla',
			['Vanilla', 'Dave Engine', 'JS Engine', 'Forever Engine', 'Hide']);
		addOption(option);

		var option:Option = new Option('Platform Badge',
			"If checked, a small icon of the platform you're playing on (Windows, Android, web...) sits on top of the watermark.",
			'platformWatermark',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Bot Txt Style:',
			"How would you like your Botplay text to look?",
			'botTxtStyle',
			'string',
			'Vanilla',
			['Vanilla', 'JS Engine', 'Dave Engine', 'Doki Doki+', 'TGT V4', 'VS Impostor', 'Hide']);
		addOption(option);

		var option:Option = new Option('Strum Light Up Style:',
			"How would you like the strum animations to play when lit up? \nNote: Turn on 'Light Opponent/Botplay Strums' to see this in action!",
			'strumLitStyle',
			'string',
			'Full Anim',
			['Full Anim', 'BPM Based']);
		addOption(option);

		var option:Option = new Option('BF Icon Style:',
			"How would you like your BF Icon to look like?",
			'bfIconStyle',
			'string',
			'Default',
			['Default', 'VS Nonsense V2', 'Leather Engine', 'Doki Doki+', "Mic'd Up", 'FPS Plus', "OS 'Engine'"]);
		addOption(option);

		var iconStyleList:Array<String> = Mods.mergeAllTextsNamed('images/icons/list.txt', 'preload', true);
		if (iconStyleList.length > 0)
		{
			iconStyleList.insert(0, 'Default'); //Default set always comes first
			if (!iconStyleList.contains(ClientPrefs.iconStyle))
				ClientPrefs.iconStyle = iconStyleList[0];
			var option:Option = new Option('Health Icon Style:',
				"Which health-icon set would you like? Characters a set does not cover fall back to the Default icons.",
				'iconStyle',
				'string',
				'Default',
				iconStyleList);
			addOption(option);
		}

		var ratingSpriteList:Array<String> = Mods.mergeAllTextsNamed('images/ratings/list.txt', null, true);
		if (ratingSpriteList.length > 0)
		{
			ratingSpriteList.insert(0, 'Default'); //Default skin always comes first
			if (!ratingSpriteList.contains(ClientPrefs.ratingType))
				ClientPrefs.ratingType = ratingSpriteList[0];
			var option:Option = new Option('Rating Style:',
				"Which style for the rating popups would you like?",
				'ratingType',
				'string',
				'Default',
				ratingSpriteList);
			addOption(option);
		}

		var option:Option = new Option('Simple Rating Popups',
			"If checked, the rating popup will be a much simpler popup.\nEasy on the eyes, and less clutter for the HUD!",
			'simplePopups',
			'bool',
			false);
		addOption(option);

		var option:Option = new Option('Icon Bounce:',
			"Which icon bounce would you like?",
			'iconBounceType',
			'string',
			'Golden Apple',
			['Golden Apple', 'Dave and Bambi', 'Old Psych', 'New Psych', 'VS Steve', 'Plank Engine', 'Strident Crisis', 'None']);
		addOption(option);

		var option:Option = new Option('Health Tweening',
			"If checked, the health will adjust smoothly.",
			'smoothHealth',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Smooth Health Bug',
			'This was too cool to be removed, apparently.\nIf checked the icons will be able to go past the normal boundaries of the health bar.',
			'smoothHPBug',
			'bool',
			false);
		addOption(option);

		var option:Option = new Option('Flashing Lights',
			"Uncheck this if you're sensitive to flashing lights!",
			'flashing',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Flash Intensity',
			"Scales camera flash brightness and duration. Flashing Lights must be enabled.",
			'flashIntensity',
			'percent',
			1);
		addOption(option);

		var option:Option = new Option('Show Photosensitivity Warning',
			'Shows the flashing-lights warning screen on startup.\nRe-checking this displays the warning again the next time Title loads.',
			'showPhotosensitivityWarning',
			'bool',
			true);
		option.onChange = options.helpers.OptionsMenuHelpers.syncPhotosensitivityWarningState;
		addOption(option);

		var option:Option = new Option('Reduced Motion',
			'Disables camera beat bops, event zooms, screen shakes, menu checkerboard motion,\nand dialogue shake effects.',
			'reducedMotion',
			'bool',
			false);
		option.onChange = () -> MovingCheckerboard.refreshAll();
		addOption(option);

		var option:Option = new Option('Camera Zooms',
			"If unchecked, the camera won't zoom in on a beat hit.",
			'camZooms',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Camera Effects Intensity',
			'Strength of camera beat bops, event zooms and shakes.\nReduced Motion overrides this setting and disables these effects.',
			'cameraFxIntensity', 'percent', 1);
		option.minValue = 0;
		option.maxValue = 1;
		option.changeValue = 0.01;
		option.scrollSpeed = 1;
		option.decimals = 2;
		addOption(option);

		var option:Option = new Option('Show Notes',
			"If unchecked, the notes will be invisible. You can still play them though!",
			'showNotes',
			'bool',
			true);
		addOption(option);

		// Gated by PlatformSupport's `shaders` capability via Option.isSupported(),
		// so it hides on Flash/AIR/Neko without a compile-time branch here.
		var option:Option = new Option('Distant Notes',
			'Adds perspective to the note field. Requires shaders and temporarily enables Middlescroll.\nTakes effect when starting or restarting a song.',
			'distantNotes', 'bool', false);
		addOption(option);

		var option:Option = new Option('Score Text Zoom on Hit',
			"If unchecked, disables the Score text zooming\neverytime you hit a note.",
			'scoreZoom',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Health Bar Transparency',
			'How transparent should the health bar and icons be?\n(0% = fully opaque, 100% = fully visible!)',
			'healthBarAlpha',
			'percent',
			1);
		option.scrollSpeed = 1.6;
		option.minValue = 0.0;
		option.maxValue = 1;
		option.changeValue = 0.1;
		option.decimals = 1;
		addOption(option);

		#if !mobile
		var option:Option = new Option('FPS Counter',
			'If unchecked, hides FPS Counter.',
			'showFPS',
			'bool',
			true);
		addOption(option);
		option.onChange = onChangeFPSCounter;
		#end
		var option:Option = new Option('Commit Watermark',
			"Shows this build's commit id and how many commits behind the latest main branch it is, in the bottom-right corner.\nThe counter is checked once per session.",
			'showCommitWatermark',
			'bool',
			true);
		addOption(option);
		option.onChange = onChangeCommitWatermark;
		
		var option:Option = new Option('Legacy FPS UI',
			'Restore the old FPS overlay, including peak RAM and optional debug information.',
			'legacyFPSUI', 'bool', false);
		addOption(option);
		option.onChange = updateFPSText;

		var option:Option = new Option('Show RAM Usage',
			"If checked, the game will show your RAM usage.",
			'showRamUsage',
			'bool',
			true);
		addOption(option);
		option.onChange = updateFPSText;

		var option:Option = new Option('Show Peak RAM Usage',
			"If checked, the legacy FPS UI will show your maximum RAM usage.",
			'showMaxRamUsage',
			'bool',
			true);
		addOption(option);
		option.onChange = updateFPSText;

		var option:Option = new Option('Show Debug Info',
			"If checked, the legacy FPS UI will show additional debug info.\nRequires FPS Counter and Legacy FPS UI.",
			'debugInfo',
			'bool',
			false);
		addOption(option);
		option.onChange = updateFPSText;

		var option:Option = new Option('Show Frame Profiler',
			"If checked, Legacy FPS UI displays frame timings, allocations and GC pauses.\nF3 toggles this; F6 exports a report to debug/log/.",
			'frameProfiler',
			'bool',
			false);
		addOption(option);
		option.onChange = updateFPSText;

		var option:Option = new Option('Botplay Text Fading',
			"If checked, the botplay text will do cool fading.",
			'botTxtFade',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Pause Screen Song:',
			"What song do you prefer for the Pause Screen?",
			'pauseMusic',
			'string',
			'Tea Time',
			['None', 'Breakfast', 'Tea Time']);
		addOption(option);
		option.onChange = onChangePauseMusic;

		if (!DateUtils.isAprilFools()) {
			var option:Option = new Option('Menu Song:',
				"What song do you prefer when you're in menus?",
				'daMenuMusic',
				'string',
				'Default',
				['Default', 'Anniversary', 'Mashup', 'Base Game', 'DDTO+', 'Dave & Bambi', 'Dave & Bambi (Old)', 'VS Impostor']);
			addOption(option);
			option.onChange = onChangeMenuMusic;

			// Menu audio is mixed separately from gameplay audio (see backend.MenuMusic):
			// this scales only the menu theme, and the fade hides the cut on the way
			// into a song.
			var volumeOption:Option = new Option('Menu Music Volume',
				'How loud the menu song plays.\nGameplay audio keeps its own volume, and the\nvolume keys still apply on top of this.',
				'menuMusicVolume',
				'percent',
				1);
			addOption(volumeOption);
			volumeOption.scrollSpeed = 1.6;
			volumeOption.changeValue = 0.1;
			volumeOption.decimals = 1;
			volumeOption.onChange = onChangeMenuMusicVolume;

			var fadeOption:Option = new Option('Fade Menu Music',
				'Checked: the menu song fades out while a song loads.\nUnchecked: it is cut as soon as the song starts.',
				'menuMusicFade',
				'bool',
				true);
			addOption(fadeOption);
		}

		#if CHECK_FOR_UPDATES
		var option:Option = new Option('Check for Updates',
			'On Release builds, turn this on to check for updates when you start the game.',
			'checkForUpdates',
			'bool',
			true);
		addOption(option);
		#end

		var option:Option = new Option('Combo Stacking',
			"If unchecked, Ratings and Combo won't stack, saving on System Memory and making them easier to read",
			'comboStacking',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Moving Menu Checkerboard',
			"Shows the animated checkerboard behind Phoenix's main menus.\nDisable it for a cleaner background or to avoid constant motion.",
			'movingMenuCheckerboard',
			'bool',
			true);
		addOption(option);
		option.onChange = MovingCheckerboard.refreshAll;

		var option:Option = new Option('Loading Pie Dial',
			"Checked: loading screens show a FlxPieDial in the bottom-left corner.\nUnchecked: uses the classic bottom progress bar.",
			'loadingPieDial',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Loading Dial Color:',
			"Color of the bottom-left FlxPieDial shown on loading screens.",
			'loadingPieDialColor',
			'string',
			LoadingDialLogic.DEFAULT_COLOR,
			LoadingDialLogic.colorNames());
		addOption(option);

		var option:Option = new Option('Hold to Confirm',
			"Destructive actions (deleting a mod/save/chart, leaving a song,\n"
			+ "resetting settings) need a held press instead of a single tap.\n"
			+ "Unchecked uses a second confirmation instead - never a single tap.",
			'holdToConfirm',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Hold Duration: ',
			"How long a destructive press must be held, in seconds.\nLarger values help on shaky touchscreens. Only used by Hold to Confirm.",
			'holdToConfirmTime',
			'float',
			0.65);
		option.minValue = 0.3;
		option.maxValue = 2;
		option.changeValue = 0.05;
		option.scrollSpeed = 0.5;
		option.decimals = 2;
		option.displayFormat = '%vs';
		addOption(option);

		var option:Option = new Option('UI Scale',
			"Scales menu text, row spacing, checkboxes and value labels together,\nso the whole menu grows or shrinks instead of just the fonts.\n100% is the original size. Applies live while you change it.",
			'uiScalePercent',
			'int',
			100);
		option.minValue = 50;
		option.maxValue = 200;
		option.changeValue = 5;
		option.displayFormat = '%v%';
		addOption(option);
		option.onChange = function() {
			// Live preview: rescale the menu the player is looking at right now.
			applyUIScale();
			ClientPrefs.saveSettings();
		};

		#if ACHIEVEMENTS_ALLOWED
		var popupOption:Option = new Option('Achievement Popups',
			'Choose full, compact, or hidden achievement notifications.',
			'achievementPopups', 'string', 'Full', ['Full', 'Compact', 'Off']);
		addOption(popupOption);
		#end

		var option:Option = new Option('Alphabet Style:',
			"How the alphabet draws menu text.\nFont: glyphs from a real font, crisp at any size.\nImage: the classic alphabet spritesheet.",
			'alphabetStyle',
			'string',
			AlphabetFont.STYLE_FONT,
			AlphabetFont.styles());
		addOption(option);
		option.onChange = onChangeAlphabet;

		var option:Option = new Option('Alphabet Font:',
			"Which font the alphabet uses. Only applies when Alphabet Style is Font.",
			'alphabetFont',
			'string',
			AlphabetFont.DEFAULT_FONT,
			AlphabetFont.fontNames());
		addOption(option);
		option.onChange = onChangeAlphabet;

		var option:Option = new Option('Enable Alphabet anti-aliasing',
			"If checked, smooths menu alphabet letters. Disable this if it causes rendering issues.",
			'alphabetAntialiasing',
			'bool',
			true);
		addOption(option);
		option.onChange = onChangeAlphabet;

		var option:Option = new Option('Main Menu Tips',
			"If unchecked, hides those tips at the top in the main menu!",
			'tipTexts',
			'bool',
			true);
		addOption(option);

		var option:Option = new Option('Dialogue Speed',
			'Scales how fast dialogue boxes type out characters (1x = normal speed).',
			'dialogueSpeedMult',
			'float',
			1.0);
		option.minValue = 0.25;
		option.maxValue = 5.0;
		option.changeValue = 0.25;
		option.scrollSpeed = 1.5;
		option.decimals = 2;
		option.displayFormat = '%vx';
		addOption(option);

		var option:Option = new Option('Instant Dialogue Text',
			'If checked, reveals each line of dialogue immediately instead of typing letter by letter.',
			'instantDialogueAdvance',
			'bool',
			false);
		addOption(option);

		var option:Option = new Option('Dim Dialogue Background',
			'Darkens the gameplay background behind Psych dialogue boxes so text is easier to read.',
			'dimDialogueBackground',
			'bool',
			false);
		addOption(option);

		var option:Option = new Option('Hide Dialogue Box',
			'Hides the decorative dialogue bubble sprite while keeping portraits and text visible.',
			'hideDialogueBox',
			'bool',
			false);
		addOption(option);

		#if DISCORD_ALLOWED
		var option:Option = new Option('Discord Rich Presence',
			"Uncheck this to prevent accidental leaks, it will hide the Application from your \"Playing\" box on Discord",
			'discordRPC',
			'bool',
			true);
		option.onChange = backend.DiscordClient.check;
		addOption(option);

		#if (hxdiscord_rpc && !android)
		var option:Option = new Option('Discord Auto Reconnect',
			'Automatically retry Discord Rich Presence after a disconnection. Turning this on also retries the connection.',
			'discordAutoReconnect',
			'bool',
			true);
		option.onChange = function() {
			if (ClientPrefs.discordAutoReconnect && ClientPrefs.discordRPC)
				backend.DiscordClient.retryConnection();
		};
		addOption(option);
		#end
		#end

		var option:Option = new Option('Use Psych Engine\'s Crash Window',
			"If checked, it will use the Original Psych Engine's Crash Window instead of the UI Type.",
			'peOGCrash',
			'bool',
			false);
		// The native window pop-up does not exist on Flash/AIR; those builds
		// always show the in-game Crash state.
		addOption(option.onlyOn(['!flash']));

		cameras = [FlxG.cameras.list[FlxG.cameras.list.length-1]];

		addBackupOptions();

		super();
		add(notes);
	}

	override function changeSelection(change:Int = 0)
	{
		super.changeSelection(change);

		if(noteOptionID < 0) return;

		for (i in 0...Note.colArray.length)
		{
			var note:StrumNote = notes.members[i];
			if(notesTween[i] != null) notesTween[i].cancel();
			if(optionsArray[curSelected].name == 'Note Skins:')
				notesTween[i] = FlxTween.tween(note, {y: noteY}, Math.abs(note.y / (200 + noteY)) / 3, {ease: FlxEase.quadInOut});
			else
				notesTween[i] = FlxTween.tween(note, {y: -200}, Math.abs(note.y / (200 + noteY)) / 3, {ease: FlxEase.quadInOut});
		}
	}

	function onChangeNoteSkin()
	{
		notes.forEachAlive(function(note:StrumNote) {
			changeNoteSkin(note);
			note.centerOffsets();
			note.centerOrigin();
		});
	}

	function onChangeNoteAccessibility()
	{
		options.helpers.OptionsMenuHelpers.refreshNoteAccessibilityColors();
		notes.forEachAlive(function(note:StrumNote) {
			final colors = objects.NoteColors.laneRGB(note.noteData, false);
			if (note.rgbShader != null && colors != null && colors.length >= 3)
			{
				@:bypassAccessor
				{
					note.rgbShader.r = colors[0];
					note.rgbShader.g = colors[1];
					note.rgbShader.b = colors[2];
				}
			}
		});
	}

	function changeNoteSkin(note:StrumNote)
	{
		var skin:String = Note.defaultNoteSkin;
		var customSkin:String = skin + NoteHelpers.getNoteSkinPostfix();
		if(Paths.fileExists('images/$customSkin.png', IMAGE)) skin = customSkin;

		note.texture = skin; //Load texture and anims
		note.reloadNote();
		note.playAnim('static');
	}

	var changedMusic:Bool = false;
	function onChangePauseMusic()
	{
		if(ClientPrefs.pauseMusic == 'None')
			FlxG.sound.music.volume = 0;
		else
			FlxG.sound.playMusic(Paths.music(Paths.formatToSongPath(ClientPrefs.pauseMusic)));

		changedMusic = true;
	}

	var menuMusicChanged:Bool = false;
	function onChangeMenuMusic()
	{
		// Restarts the theme through the helper, so it starts at the preferred
		// menu volume (and with the mod fallback) instead of a hardcoded 1.
		Paths.playMenuMusic(true);
		menuMusicChanged = true;
	}

	function onChangeMenuMusicVolume()
	{
		// Live preview: the menu track is already playing behind this menu.
		MenuMusic.applyVolume();
	}

	override function destroy()
	{
		if(changedMusic) Paths.playMenuMusic(true);
		super.destroy();
	}

	/** Rebuilds every alphabet on screen after the style or font changed. */
	function onChangeAlphabet()
	{
		// Drop the old glyph frames first. Reloading against the previous atlas and then
		// clearing it leaves live letters pointing at stale frames; individual letters can
		// then fall back to the spritesheet while newly-created letters use the font.
		AlphabetFontRenderer.clearCache();
		Alphabet.reloadAll();
	}

	function onChangeFPSCounter()
	{
		if(Main.fpsVar != null)
			Main.fpsVar.visible = ClientPrefs.showFPS;
	}

	function onChangeCommitWatermark()
	{
		if(Main.commitWatermark != null)
			Main.commitWatermark.visible = ClientPrefs.showCommitWatermark;
	}
	
	function updateFPSText()
	{
		if(Main.fpsVar != null)
			Main.fpsVar.updateText(); // force update the text
	}
}
