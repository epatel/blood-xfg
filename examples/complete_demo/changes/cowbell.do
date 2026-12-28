# A new sound, in both kits and in the fill. The programs, the page, the cover and the database all get it.
isa kits.studio.sounds.bell kinds.tone
set kits.studio.sounds.bell.label Cowbell
set kits.studio.sounds.bell.color '#5f8f4e'
set kits.studio.sounds.bell.pitch 540
set kits.studio.sounds.bell.drop 0
set kits.studio.sounds.bell.gain 0.4
isa kits.studio.sounds.bell.partials.a kinds.partial
set kits.studio.sounds.bell.partials.a.ratio 1.5
set kits.studio.sounds.bell.partials.a.level 0.7
isa kits.studio.sounds.bell.track kinds.track
set kits.studio.sounds.bell.track.sound kits.studio.sounds.bell
set kits.studio.sounds.bell.track.steps '[1, 4, 7]' --type list
isa patterns.fill.tracks.bell kits.studio.sounds.bell.track
