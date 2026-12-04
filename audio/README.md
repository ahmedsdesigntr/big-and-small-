# Dev ve Peri: Sound & Music Pack

Everything is .ogg at 44.1 kHz. Sound effects are mono and music is stereo. Every file peaks at -3 dB, except gesture_nod, which peaks at -12 dB on purpose so it sounds cold and distant.

## Loops (set Loop = on)
- music_villa, music_tension, music_boss: about 70 s each. The end is crossfaded into the start, so the loop point doesn't click.
- glide_loop (2 s), vent_wind_loop (3 s), spirit_loop (3 s), hold_gate (2 s)
- music_ending (25 s) plays once and does not loop.

## Variations (pick one at random each time it plays)
step_kaya_a/b/c, step_lira_a/b/c, land_crate_a/b/c, jump_kaya_a/b, jump_lira_a/b, wing_flap_a/b, lift_a/b, throw_a/b

## Where each sound came from
**ElevenLabs (AI-generated):** all 4 music tracks, spirit_out, spirit_return, body_leap, ground_slam, wall_break, clue_pickup, gesture_nod, gesture_highfive, game_start, crystal_break, chandelier_fall, mavren_stunned

**Code-synthesized:** all the others. These 9 are temporary stand-ins until the ElevenLabs versions are made: iron_gate_open, gesture_fistbump, room_complete_cold, room_complete_warm, room_complete_joy, mavren_slam, mavren_spirit_dash, crystal_shield_hit, final_blow

## Godot tips
- Folders: `audio/music/` for the 4 tracks, `audio/sfx/` for every sound effect.
- Turn looping on for the loop files: select the file in the FileSystem dock, open the **Import** tab, tick **Loop**, then click **Reimport**. You can also set it in code with `stream.loop = true`.
- Footsteps and impacts: use an `AudioStreamRandomizer` holding the _a/_b/_c files, with a random pitch of about 0.9–1.1, so they repeat less noticeably.
- The room restart sound is 0.5 s long, the same as the room reset.

## Credits
The music and some sound effects were made with ElevenLabs on the free plan, which requires attribution. Add "Music and sound effects: ElevenLabs" to your credits screen or jam page.
