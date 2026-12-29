# Art and sound production

All animal executives, animation, arena geometry, prop designs, scripts, names and economics are original to this project. Only pre-generated art and sound ship. No runtime generation services, accounts or cloud credentials.

## Title illustration

Built-in ImageGen, saved as [game/assets/opening.png](../game/assets/opening.png). Prompt follows.

> Use case: stylized-concept
> Asset type: edge-to-edge 16:9 illustration for the title screen of an original satirical video game. Native cinematic landscape format, as wide as possible. Art only, ZERO typography, letters, logo, numbers, UI, frame or watermark.
> Subject: a joyfully crooked band of three highly stylized, charming adult animal executives in a split-second midair heist over an opulent art deco financial district. On the RIGHT HALF huge main character in mid-jump, a stout pink boar CEO with a small swept mustard-blond pompadour, two pig ears, square oversized black sunglasses with gold rims, round pig snout and a huge impish toothy grin. Wearing a very dark navy fitted pinstripe double breasted business suit with tactile fabric, white shirt, bright coral-red tie flying in the air and gold cufflinks. Powerful playful pose, one fist coming toward the camera, running in midair. He grips a flying-open chocolate brown leather attaché case ejecting stylized blank mint green paper banknotes and shiny gold coins. Behind him on the far right a smaller slim outraged orange fox in a vermilion blazer falling backwards. Near lower center-right, a small indignant black cat banker in a teal suit. Thin fun graphic trails of bills sweep from the case past them. Make the boar's face iconic, very large and clearly the focus. Big shapes and expressive faces.
> Composition: extremely important to GROUP ALL 3 CHARACTERS ON RIGHT HAND SIDE OF THE IMAGE. The boar's face at x=71%,y=35%, fill right 55% with the awesome dramatic near-camera action. The LEFT 40% is uninterrupted cool deep petrol blue open sky with subtle soft clouds and distant low shadowy skyscrapers at the bottom. Leave ALL of left side clear for menu type that I will overlay separately. Don't put an object there. Full bleed background. Electric tilted camera in the midst of a spectacular fall between exquisite emerald-glass and gold skyscrapers with art deco cornices. A warm tangerine sun and coral sunset behind the boar on the right. No stock charts. Darker saturated teal blue tones framing the edges. Gorgeous bright rim light. Wide angle foreshortening. 
> Style: impeccably art-directed high-end 3D animated feature key art with tactile stylized surfaces, big graphic silhouettes, warm bounce, charming sharp facial expressions, sculpted toy-like ears and hair, punchy cinematic lighting, crisp shapes. Subtle atmospheric depth, joyous, mischievous. Original character designs only. No guns, no human characters, no text anywhere.

## Music

Original instrumental material made with Sound. Source recordings and private continuation data stay out of version control. Arrangement, editing and in-game mixing are separate from generation.

- opening · Original instrumental for the lobby and board of a luxurious, absurd corporate heist party game. A cocky playful strut at precisely 108 BPM in 4/4. Funky muted electric guitar chops, plucked upright bass, tight live drums, short harmonized trombone and cup-muted trumpet phrases, sparse vibraphone and clavinet replies. Confident chromatic bass walk and mischievous stops, a warm minor jazz-funk groove with flashes of sunny major. First downbeat starts immediately, the live ensemble trades motifs in the middle, switch to brushed snare for a few bars and return to the punchy opening groove. Loops over 36 bars with the final turnaround pointing back to beat one, no final button or fade. Rich clean stereo studio sound, no voices, no sound effects.
- rooftop · Original instrumental for a frenzied cartoon rooftop prizefight, 144 BPM straight 4/4. Low fuzzy synth bass bouncing off a gritty surf guitar riff, tight breakbeat drums and cocky baritone sax stabs with a wall of brass shouting back instrumentally. An immediate kick with confident rhythmic improvisation, sharp little pauses and a final 8 bar crescendo that turns straight back into the opening. Gutsy, energetic, no vocals, no SFX. Clean stereo mix. Make the 32 bars loop on the downbeat without a fade.
- mine · Original instrumental for a high-speed underground gem hunt. 120 BPM, 4/4 over 28 bars. Suspenseful plucked marimba ostinato over hollow toms, clicking rhythm, deep funky upright bass, metallic vibraphone and sly clarinet. A glitter of bright glassy arpeggios against earthy wood and percussion. Begins on beat one, grows tense and dazzling with a rising half-step then reconnects to the beginning for looping. No voices or ambient FX, clean stereo game music.
- ride · Original instrumental driving theme for a frantic comedy getaway with everyone in armored company cars. Brash disco funk and racing electro, tight 128 BPM, 32 bars over a syncopated slap bass groove with rock drums, staccato string ostinatos and distorted synth brass with an aspirational soaring lead in the second half. Start in motion, narrow breakdown in the middle then big ascending finish landing on the opening beat for seamless looping. Clean punchy stereo, instrumental only, no crowd or vehicle effects.

## Effects and fanfare

- clash · Cartoon game collision effect. A powerful quick whoosh, followed immediately by a big leather briefcase whacking a wooden crate, a sharp comical thwack with deep low end and tiny rattling contents. Crisp, close dry stereo, fast transient, immediate onset, tail dies into silence by 1 second. No voices or music.
- victory · Short original exuberant big band game show winner fanfare at 136 bpm, 4.5 seconds. Quick opening snare roll, victorious bright sax and trumpets play a cheeky rising original phrase and finish with an accented, definitive brass chord and splash cymbal. End with short clean natural reverb decay. No speech or vocals.
- dice · Dry close-up Foley for an original video game, one heavy polished ivory die hurtles onto a wood table, bouncing and tumbling in a short rapid burst of lively clicks, slows to a final tick. Start very quickly, settle by 0.95 seconds and end silent. No other effects or music.
- coins · An original isolated game sound effect, close perspective. A satisfying mechanical chunk-ching as a chunky metal cash register opens instantly and a tightly packed handful of gold coins clinks onto a polished hard desk, a bright double bell, quick decay to clean silence by 1.8 seconds. Dry stereo Foley only. No voices or music.

Sound effects and music were loudness-adjusted and lightly faded at file boundaries. The four longer tracks use stereo MP3. Effects and the victory flourish use mono PCM for fast playback. Some effects change pitch in response to an action. Additional procedural game sounds do not contain musical passages.

## Cast and type

Godot models and animation in [actor.gd](../game/view/actor.gd) also supply [the portraits](../game/assets/faces). Rebuild them with [portraits.gd](../tools/portraits.gd). Barlow and Barlow Condensed from [Google Fonts](https://github.com/google/fonts/tree/main/ofl/barlow) are bundled with their SIL Open Font Licenses in [assets/fonts](../game/assets/fonts).

## The announcer

Sound supplied the English announcer through its read-only VoiceCaster library. After comparing two sports commentary voices, I chose the one with a lively, compact delivery and clear punchlines. The recordings in `game/assets/announcer` are 40 edited mono cues. A second session with the same performer added calls for the alternate objectives, auctions, cards, first deeds and close finishes. It also replaced the old driving instruction with two descriptive calls at the automatic role change. Each take has its own fades and level adjustment. No synthesis runs during play. The [English script and event rules](../game/booth.gd) also drive optional captions on this device. The game keeps both channels independent. The performance direction was

> Clean, dry studio recording of a single performer delivering separate short announcements for a satirical party game. Play to the room with a confident, lively grin. The exciting calls have strong first consonants and satisfying full stops, the jokes are understated asides. Crisp, consistent close mic, natural conversational timing, articulate and projected. Each cue is its own complete take. Hold a full silent beat between lines. Let each final consonant finish cleanly. Say each line exactly once.

The private gameplay preview uses the game's own renderers, an edited timeline and the in-game follow camera for the parachute shot. A script repeats the same rent duel with seed 476 and the same six decisions on wagers. Music comes from the opening theme and the victory fanfare. Run `tools/preview.sh` on a desktop with the Godot project imported and FFmpeg with libx264 installed. The output is `build/Capitalist Party - Gameplay.mp4`.

## Music shifts and scoring feedback

The city score now changes in thirds across a match. The game pauses the outgoing city track after its crossfade to an arena so the following return continues that arrangement. First and second visits to a sport use the original theme. Its alternate scoring objective has a separate arrangement. This is also true in practice and saved highlights. The local music slider controls all nine loops.

Sound supplied the following five new original instrumentals. Each stereo mix uses a 48 kHz Ogg Vorbis file at quality 5. I edited out repeated sections, checked downbeat joins and adjusted the level of each final file against the game mix. The duration and loudness columns describe the shipped edit as decoded by FFmpeg.

| Score | Direction | Duration | Integrated loudness |
|---|---|---:|---:|
| Dusk | Sly 120 BPM bossa nova with upright bass, muted brass, flute and nylon guitar | 47.99 s | −16.9 LUFS |
| Night | 125 BPM funk with strings and baritone sax over bass and congas | 46.04 s | −17.8 LUFS |
| Market Share | Rooftop electro swing with brass, distorted bass and breaks at 150 BPM | 57.60 s | −16.9 LUFS |
| Pay Dirt | Playful 135 BPM fiddle and banjo chase with a bass and drum break | 64.00 s | −17.3 LUFS |
| Express Lane | Racing breaks at 176 BPM with synth chords and an electric guitar lead | 60.00 s | −17.5 LUFS |

Three new mono effects were made with Sound. A short jewel clink rewards a gold seam. A lower version confirms time scored in the rooftop ring, throttled to protect the other cues. A metal stamp with a quick high tone confirms a successful gate. A burst of studio applause accompanies a local roof knockout or the final standings. Pending choices get a quiet wooden countdown during their last three seconds. It stops as soon as everyone on this device has answered. The announcer and captions pause with local play. Online they follow the match clock through menus.

The source WAVs and private continuation files stay in the developer's workspace. The [mix](../game/mix.gd) selects the game assets. [Audio tests](../tests/announcer.gd) exercise the nine music routes, clock, scoring, replays, mute behavior and announcer.
