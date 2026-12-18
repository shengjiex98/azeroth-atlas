/* Story selections for the RestedXP Forever Alliance Dungeon Guide. */
(function (root) {
  'use strict';

  const chapter = (title, stepIds, recap, ...text) => ({ title, stepIds, recap, text });
  const ending = (title, ...text) => ({ title, text });
  const person = (id, chapter, name, role) => ({ id, chapter, name, role });
  const story = (hook, chapters, meaning, sourceIds, links = [], cast = []) =>
    ({ hook, chapters, meaning, sourceIds, links, cast });
  const quest = (id, title, note) => ({ title, url: 'https://www.wowhead.com/forever/quest=' + id, note });

  const sources = {
    'guide-sunnyglade': quest(96085, 'Upstream Contamination', 'Sister Rowland traces the soldiers’ illness to contaminated water.'),
    'guide-ryan': quest(94893, 'Delivering Closure', 'Brant sends Ryan’s crest to Abigail Lawson in Stormwind.'),
    'guide-twilight-threat': quest(94894, 'The Twilight Threat', 'Farholde’s appeal and Bolvar’s response.'),
    'guide-eastsea': quest(95119, 'Unfriendly Competition', 'The first of the wharfmaster’s quests against the Eastsea raiders.'),
    'guide-myzrael': quest(656, 'Summoning the Princess', 'Theldurin’s instructions for returning Myzrael to her prison.'),
    'guide-new-plague': quest(660, 'Hints of a New Plague?', 'Kinelory’s investigation at Go’Shek Farm.'),
    'guide-perenolde': quest(543, 'The Perenolde Tiara', 'Count Ridgewell’s request for the Alterac heirloom.'),
    'guide-drowned': quest(95788, 'Magics of the Drowned City', 'Dibbs explains the connection to Kurzen and asks for fetishes from I’lalai.'),
    'guide-razorfen': quest(3525, 'Extinguishing the Idol', 'Belnistrasz’s ritual at the idol in Razorfen Downs.'),
    'guide-badlands': quest(723, 'Prospect of Faith', 'Hammertoe sends the findings back to Prospector Ryedol.'),
    'guide-bloodsail': quest(608, 'The Bloodsail Buccaneers', 'Fleet Master Seahorn sends you to confront the Bloodsail commanders.'),
    'guide-kurzen': quest(202, 'Colonel Kurzen', 'Lieutenant Doren asks you to go into Kurzen’s compound.'),
    'guide-cortello': quest(626, 'Cortello’s Riddle', 'The final riddle and the location of Cortello’s treasure.'),
    'guide-sharpbeak': quest(2992, 'The Divination', 'Thadius Grimshade uses Nekrum’s medallion in the search for Sharpbeak.'),
    'guide-courier': quest(4265, 'Freed from the Hive', 'The silithid pod holding the missing courier.'),
    'guide-silithid': quest(10, 'The Scrimshank Redemption', 'The search for Scrimshank at the Tanaris hive.'),
    'guide-noggenfogger': quest(2662, 'Noggenfogger Elixir', 'Marin presents the mixture after Sprinkle supplies the secret ingredient.'),
    'guide-oox': quest(3721, 'An OOX of Your Own', 'Oglethorpe’s reward for retrieving the stranded homing robots.'),
    'guide-torch': quest(3481, 'Trinkets…', 'The hoard left behind after the sentry towers are lit.'),
    'guide-taste': quest(4024, 'A Taste of Flame', 'Cyrus asks for proof of Bael’Gar’s defeat.'),
    'guide-janice': quest(5051, 'Two Halves Become One', 'What the two pieces of the good luck charm mean to Janice.'),
    'guide-jaedenar': quest(5165, 'Dousing the Flames of Protection', 'Greta sends you back into Shadow Hold with the cleansed water.'),
    'guide-arkonarin': quest(5203, 'Rescue From Jaedenar', 'Arko’narin escapes Shadow Hold.'),
    'guide-equinex': quest(2879, 'The Stave of Equinex', 'Troyas directs you to the old monolith in Feralas.'),
    'guide-arcane-runes': quest(3449, 'Arcane Runes', 'Tymor commissions four rubbings from the Ruins of Eldarath.'),
    'guide-alcaz': quest(95194, 'Our Man in Theramore', 'Shaw’s report of a man claiming to be Varian.'),
    'guide-somber': quest(95263, 'Somber News', 'The report you carry from the prison to Sully.'),
    'guide-iron-chains': quest(96335, 'The Man in the Iron Chains', 'Alcaz’s other prisoner and the key to his shackles.'),
    'guide-linken': quest(3845, 'It’s a Secret to Everybody', 'The belongings in the pack recovered from the water.'),
    'guide-blazerunner': quest(3962, 'It’s Dangerous to Go Alone', 'Linken’s instructions for facing Blazerunner.'),
    'guide-wildkin': quest(4901, 'Guardians of the Altar', 'Ranshalla’s journey to the Altar of Elune.'),
    'guide-masquerade': quest(6403, 'The Great Masquerade', 'Windsor’s march and Bolvar’s account of the broken enchantment.'),
    'guide-moira': quest(4363, 'The Princess’s Surprise', 'Moira’s response after Dagran dies.'),
    'guide-blightcaller': quest(6186, 'The Blightcaller Cometh', 'Flint sends the discovery about Nathanos back to Bolvar.'),
    'guide-lexicon': quest(8279, 'The Twilight Lexicon', 'Ortell asks for three chapters from the Twilight camps.'),
    'guide-southwind': quest(1126, 'Hive in the Tower', 'The silithid object inside the Southwind tower.'),
    'guide-hatchlings': quest(95569, 'Hope for Hatchlings', 'Ketharas gathers abandoned owl eggs to hatch in safety.'),
    'guide-dying-god': quest(96321, 'The Dying God', 'Velician entrusts the staff to a stranger on Hyjal.'),
    'guide-vehan': quest(92833, 'Ve’han’s Fall', 'The staff breaks Ve’han’s protection at Nordrassil Lodge.'),
    'guide-drum': quest(92329, 'Drum Up Trouble', 'Kaylaena tests her glaive thrower against Ghansurok.'),
    'guide-ghansurok': quest(93444, 'Bait the Beast', 'The final hunt for Ghansurok and why Fayran needs its heart.')
  };

  const stories = {
    sunnyglade: story(
      'Sunnyglade was fighting on two fronts. The cult attacked from outside, and the wounded grew sicker in Farholde.',
      [
        chapter('The Fields', [94877, 95329, 96081, 96082], 'You drove the Twilight raiders out of the fields and helped tend the wounded.',
          'Demar Brant sent you to Sunnyglade after the Twilight’s Hammer attacked. You found Watcher Cornelius in the field, then brought cloth to Brother Lowley and helped him dress the soldiers’ wounds.'),
        chapter('Water from Upstream', [96083, 96084, 96085], 'You traced the soldiers’ illness to a creature upstream.',
          'Brother Lowley brought Sister Rowland in when the wounded grew ill. You drew a sample from the river and followed the contamination upstream. When you reported the rotting turtle you had found there, the sister understood what the soldiers had been drinking.'),
        chapter('What the Farm Kept', [94829, 94858], 'You helped Farmer Elbrim reckon with what survived the attack.',
          'Farmer Elbrim spoke about what the Twilight attack had cost him. A discarded doll and a damaged locket were among the things you could still bring back.')
      ],
      ending('Life after the Raid', 'Saving the village meant dealing with the harm that remained when the raiders were gone. Farholde’s campaign against the cult continued on the western front.'),
      ['rg-farm', 'guide-sunnyglade'], ['riverglades-twilight'],
      [person('sister-rowland', 2, 'Sister Rowland', 'Farholde’s chapel sister, who investigated the tainted water.'),
        person('farmer-elbrim', 3, 'Farmer Elbrim', 'A Sunnyglade farmer who lost his family in the attack.')]),

    'marshal-ryan': story(
      'A field log gave Farholde a chance to find a missing marshal.',
      [
        chapter('The Field Log', [94885, 94887], 'A field log sent you to look for Marshal Ryan.',
          'You took a field marshal’s log to Demar Brant, who sent you looking for its owner. You reached Marshal Ryan, but by then he had only one request left to make.'),
        chapter('A Crest for Stormwind', [94892, 94893], 'You carried Ryan’s crest and the news of his death to Stormwind.',
          'You brought Ryan’s dying wish back to Brant, who entrusted you with the marshal’s crest. In Cathedral Square, Abigail Lawson told you how Ryan’s loss in the orc invasion hardened into a vendetta. The two had parted over his refusal to leave.')
      ],
      ending('Ryan’s War', 'The crest let Abigail hear how Ryan died. Her account of why he stayed helps explain the estrangement between Farholde and Stormwind.'),
      ['guide-ryan', 'rg-settlements'], ['riverglades-twilight'],
      [person('demar-brant', 1, 'Demar Brant', 'Knight Commander of Farholde.'),
        person('abigail-lawson', 2, 'Abigail Lawson', 'Ryan’s estranged betrothed, in Stormwind.')]),

    'riverglades-twilight': story(
      'Farholde’s war with the Horde was already straining the keep when the Twilight’s Hammer opened another front.',
      [
        chapter('The Western Front', [94879, 94886, 94888, 94889, 96015], 'You collected the cult’s writings and joined Riftan on the western front.',
          'Ashe Amberhall asked for the pages the cultists carried. Demar Brant sent you on to Sergeant Riftan, whose soldiers were fighting the Twilight’s Hammer and its ogre laborers around Krol’dok.'),
        chapter('Evidence for Stormwind', [94890, 94891, 94983, 94894], 'You took evidence of Kilgar’s defeat to Farholde and then Stormwind.',
          'Riftan sent you after Kilgar. You carried the news back to Farholde along with evidence from the cult. Brant used the victory to make another appeal to Stormwind, which you delivered to Bolvar Fordragon.'),
        chapter('What the Stronghold Held', [94997, 94998, 94982], 'You brought word of the lingering magic back and recovered the Eye of Mugg.',
          'The fighting left magical traces for Amberhall and Melanie Sable to investigate. Brant also sent you after the Eye of Mugg in Krol’dok Stronghold.')
      ],
      ending('Two Fronts', 'Bolvar acknowledged the danger and said Stormwind lacked the resources to support Brant’s campaign. Farholde still had to hold the Riverglades with its own forces.'),
      ['guide-twilight-threat', 'rg-stronghold'], ['sunnyglade', 'marshal-ryan', 'twilight-lexicon'],
      [person('ashe-amberhall', 1, 'Ashe Amberhall', 'The Farholde mage studying the cult’s evidence.'),
        person('demar-brant', 1, 'Demar Brant', 'Knight Commander of Farholde.'),
        person('sergeant-riftan', 1, 'Sergeant Riftan', 'The officer commanding the western front.')]),

    'riverglades-privateers': story(
      'The Eastsea crews tried to push the Steamwheedle traders off the Riverglades waterfront.',
      [
        chapter('Pressure on the Port', [95119, 95122, 95123], 'You hit the Eastsea crews and their powder supplies for Wharfmaster Whizzbuzz.',
          'At Powderfuse Port, Wharfmaster Whizzbuzz sent you against the Eastsea buccaneers. As the raids widened, you sabotaged the powder kegs the pirates relied on.'),
        chapter('The Admiral', [95124, 95165], 'You brought back Admiral Lamora’s loot and saw the Eastsea campaign through.',
          'You went after Admiral Lamora and returned with the loot. Whizzbuzz could see off the crews that had moved against his port.')
      ],
      ending('Who Controls the Docks', 'The wharfmaster defended a shipping route that linked the Riverglades to Tanaris. Control of the port mattered far beyond its piers.'),
      ['guide-eastsea', 'rg-settlements'], ['bloodsail'],
      [person('wharfmaster-whizzbuzz', 1, 'Wharfmaster Whizzbuzz', 'The Steamwheedle official protecting Powderfuse Port.')]),

    myzrael: story(
      'A voice in a crystal asked you to free a princess from beneath the Arathi Highlands.',
      [
        chapter('The Binding Stones', [635, 642, 651, 652], 'You gathered the elemental keys and broke the keystone of Myzrael’s prison.',
          'The shards spoke with Myzrael’s voice. At her urging, you took keys from the elementals guarding the binding stones and recovered the Rod of Order. You had already weakened the prison by the time you were sent to find her allies.'),
        chapter('A Prison with a Purpose', [653, 687, 692, 656], 'Theldurin’s fragments revealed why Myzrael was bound and how to bind her again.',
          'Gerrig Bonegrip sent you to Theldurin in the Badlands. The scroll fragments he had you recover told a different story from the one you heard in Arathi. You returned to the shards, summoned Myzrael and defeated her so she could be bound again.')
      ],
      ending('The Second Binding', 'The elementals you overcame had been keeping Myzrael imprisoned. The last quest returns you to the same shards with a very different purpose.'),
      ['guide-myzrael'], [],
      [person('myzrael', 1, 'Myzrael', 'The elemental princess who spoke through the crystal.'),
        person('theldurin', 2, 'Theldurin the Lost', 'The Badlands hermit who helped you read the fragments.')]),

    'new-plague': story(
      'Two Alliance scouts were trying to learn what the Forsaken were making at Go’Shek Farm.',
      [
        chapter('A Sealed Folder', [659, 658, 657], 'You recovered a courier’s sealed folder and met Kinelory.',
          'Phin Odelic sent you to Quae in Arathi. The information she needed was in a sealed folder carried by a Forsaken courier. After you brought it back, she put you in touch with Kinelory.'),
        chapter('Inside Go’Shek Farm', [660, 661], 'You kept Kinelory alive during her investigation and took the report to Southshore.',
          'You guarded Kinelory as she investigated the farm. Quae sent you back to Southshore with what the scouts had learned, giving Odelic evidence he could pass on.')
      ],
      ending('A Warning from Arathi', 'The investigation catches an early glimpse of Forsaken plague research, through the work of scouts who can report only what they find at the farm.'),
      ['guide-new-plague', 'ti-plague'], [],
      [person('quae', 1, 'Quae', 'The scout running the investigation.'),
        person('kinelory', 1, 'Kinelory', 'The scout who went into Go’Shek Farm.')]),

    'alterac-syndicate': story(
      'Southshore was contending with the heirs of a fallen kingdom and what they left behind.',
      [
        chapter('Contracts and Signets', [522, 523, 510, 512], 'You took an assassin’s contract to Maleb and confronted the Syndicate nobles.',
          'You took an assassin’s contract and the Syndicate’s plans to Magistrate Maleb. He wanted Baron Vardus dealt with and the nobles’ signet rings recovered. Those rings still carried the standing of families from the old kingdom.'),
        chapter('The Dark Council', [511, 514, 525, 537, 551, 554], 'You followed the Syndicate papers between Southshore and Ironforge and went after Nagaz.',
          'Loremaster Dibbs and Prospector Stormpike helped make sense of the letters. Maleb’s trail led to Nagaz and the Argus Shadow Mages. Another enchanted parchment went to Stormpike for deciphering.'),
        chapter('The Perenolde Tiara', [543], 'You recovered the Perenolde tiara from the ogre-held ruins.',
          'Count Remington Ridgewell sent you into Alterac’s ruins for a piece of the old royal regalia. The ogres held the place where a king’s family had once ruled.')
      ],
      ending('The Kingdom’s Remains', 'The same ruins hold pieces of several different stories. The Syndicate still acts in the name of old interests while collectors in Stormwind look for what survived the kingdom itself.'),
      ['al-plans', 'al-rings', 'al-kingdom', 'guide-perenolde'], [],
      [person('henry-maleb', 1, 'Magistrate Henry Maleb', 'Southshore’s magistrate.'),
        person('loremaster-dibbs', 2, 'Loremaster Dibbs', 'The Southshore scholar who took the encrypted letter.')]),

    'drowned-city': story(
      'Rumors of a sunken troll city led scholars and smugglers to the same ruins.',
      [
        chapter('The Tablets and Fetishes', [95787, 95799, 95788, 95798], 'You brought the tablets and fetishes of I’lalai back to Loremaster Dibbs.',
          'Dibbs wanted four tablets from I’lalai and fetishes he could compare with the ones Brother Nimetz had sent him. You brought back both kinds of evidence. The tablets went toward the Explorers’ League, while the magical findings reached Abra Cadabra.'),
        chapter('The Saltseers', [95789, 95791], 'You followed Krazek’s lead to voodoo artifacts and Captain Dreadrise.',
          'Krazek in Booty Bay had a different interest in the drowned city. You collected voodoo-infused artifacts for him and confronted Captain Dreadrise and his Saltseer coroner.')
      ],
      ending('A Lead from Kurzen', 'Dibbs doubted that the Skullsplitter fetishes directly caused Kurzen’s condition. The magic behind I’lalai’s return gave him another avenue to investigate.'),
      ['guide-drowned'], ['kurzen'],
      [person('loremaster-dibbs', 1, 'Loremaster Dibbs', 'The scholar comparing the jungle fetishes with finds from I’lalai.'),
        person('krazek', 2, 'Krazek', 'A Booty Bay contact with his own interest in the ruins.')]),

    'razorfen-downs': story(
      'Death’s Head cultists and the Scourge were entrenched among the quilboar of Razorfen Downs.',
      [
        chapter('The Idol', [6626, 3523, 3525], 'You fought through the Downs and protected Belnistrasz while he disabled the idol.',
          'Myriam Moonsinger sent you against the forces around the Downs. Farther in, you met Belnistrasz and held off attackers while he completed the ritual at the idol.'),
        chapter('The Coldbringer', [3636], 'You faced Amnennar the Coldbringer for Archbishop Benedictus.',
          'Benedictus had sent you to bring Light into the Downs. The trail ended with Amnennar, the lich at the heart of the Scourge presence there.')
      ],
      ending('The Scourge in the Barrens', 'Razorfen Downs shows the Scourge taking root far from Lordaeron. Stopping the idol and destroying Amnennar dealt with two parts of the infestation.'),
      ['guide-razorfen'], ['scourge-cauldrons'],
      [person('belnistrasz', 1, 'Belnistrasz', 'The prisoner who knew how to shut down the idol.')]),

    'badlands-excavation': story(
      'The Explorers’ League sent you looking for people whose work had brought them too close to Uldaman.',
      [
        chapter('Agmond’s Expedition', [707, 738, 739, 704], 'You tracked Agmond’s expedition and recovered the urn Ironband sent him to find.',
          'Stormpike sent you to Prospector Ironband. You found Agmond’s remains, fought Murdaloc and the Stonevault troggs, and later recovered the carved urn from Uldaman.'),
        chapter('A Crumpled Map', [720, 721, 722, 723], 'A map led you to Hammertoe Grez and a warning from inside Uldaman.',
          'Prospector Ryedol saw hope for Hammertoe in a crumpled map. You found the missing dwarf inside Uldaman and brought him his amulet. What he had learned sent you back to Ryedol.'),
        chapter('The Warning Reaches Ironforge', [724, 725, 726], 'You carried Hammertoe’s warning from the excavation to the authorities in Ironforge.',
          'Ryedol sent you to Historian Karnik, who brought Advisor Belgrum into the matter. What had happened at the dig now concerned people well beyond the Explorers’ League camp.')
      ],
      ending('Two Lost Prospectors', 'Agmond’s fate and Hammertoe’s warning frame Uldaman from the excavators’ side. The troggs and the dangers beneath the dig were immediate problems for the people opening it up.'),
      ['guide-badlands', 'ba-lost'], ['uldaman-discs'],
      [person('prospector-stormpike', 1, 'Prospector Stormpike', 'The League’s contact in Ironforge.'),
        person('hammertoe-grez', 2, 'Hammertoe Grez', 'The prospector missing inside Uldaman.')]),

    bloodsail: story(
      'Booty Bay’s lookouts caught sight of a rival fleet preparing to close in.',
      [
        chapter('The Correspondence', [595, 597, 576, 587, 599], 'You brought news of the Bloodsail plans back to Booty Bay.',
          'First Mate Crazz sent you to look at the Bloodsail camp outside town. The correspondence you found moved the matter up to Fleet Master Seahorn. Dizzy One-Eye and Deeg had reasons of their own to send you after the crew.'),
        chapter('The Fleet', [604, 608], 'You seized the charts and orders, then went after the fleet’s commanders.',
          'Seahorn sent you back for the Bloodsail charts and orders. You took the fight to the ships and faced Captains Stillwater and Keelhaul and Fleet Master Firallon.')
      ],
      ending('Booty Bay’s Defense', 'The correspondence, charts and commanders tell the arc of a threatened port preparing its response. The same ships also carried Cortello’s first clue.'),
      ['guide-bloodsail'], ['cortello', 'riverglades-privateers'],
      [person('fleet-master-seahorn', 1, 'Fleet Master Seahorn', 'Booty Bay’s commander against the Bloodsail fleet.')]),

    kurzen: story(
      'At the Rebel Camp, Stormwind soldiers were trying to understand what had happened to their colonel.',
      [
        chapter('The Rebel Camp', [203, 204, 205], 'You helped the rebels and brought Brother Nimetz material to study.',
          'Sergeant Yohwa sent you against Kurzen’s fighters and asked for medicines from their camp. Brother Nimetz pursued a different lead and asked you to recover the Skullsplitter fetishes.'),
        chapter('The Colonel’s Compound', [202, 95384, 95385], 'You faced Kurzen and brought mystical writings to Dudd Fizzlescroll.',
          'Lieutenant Doren sent you after Kurzen himself. You defeated the colonel and his followers. The partial notes and the torn scroll gave Dudd Fizzlescroll further material to examine.')
      ],
      ending('The Battle and the Investigation', 'Kurzen’s defeat ended the fight at his compound. Questions about the magic associated with his condition led onward to Loremaster Dibbs and the Drowned City.'),
      ['guide-kurzen', 'guide-drowned'], ['drowned-city'],
      [person('brother-nimetz', 1, 'Brother Nimetz', 'The rebel who investigated the magical connection.'),
        person('colonel-kurzen', 2, 'Colonel Kurzen', 'The commander entrenched against the former members of his expedition.')]),

    cortello: story(
      'A riddle aboard a Bloodsail ship promised something hidden far inland.',
      [
        chapter('A Soggy Scroll', [624, 625], 'You followed two riddles from the Bloodsail coast to Dustwallow Marsh.',
          'You picked up Cortello’s riddle on a pirate ship. It led to a soggy scroll in the Swamp of Sorrows, and the next clue took you into a cave in Dustwallow.'),
        chapter('The Hinterlands Falls', [626], 'The last riddle brought you to the waterfall where Cortello’s treasure lay.',
          'The musty scroll sent you across another stretch of the Eastern Kingdoms. At the waterfall on the Hinterlands coast, the trail ended at Cortello’s treasure.')
      ],
      ending('The Journey Was the Clue', 'The treasure hunt ties together three later stops on the route. Each scroll gives the next place through a riddle.'),
      ['guide-cortello'], ['bloodsail']),

    'sunken-temple': story(
      'An Explorers’ League inquiry and a study of old troll stonework both led below the Pool of Tears.',
      [
        chapter('Finding the Temple', [1448, 1449, 1450, 1451, 1452, 1469], 'You found the temple and took Rhapsody’s account back to Brohann.',
          'Brohann Caskbelly sent you to find the ruins in the Swamp of Sorrows. His inquiry then took you through the Wildhammers to Rhapsody Shindigger. After assembling Rhapsody’s drink from ingredients across Kalimdor, you heard his tale and returned with it to Stormwind.'),
        chapter('Tablets and Statues', [1475, 3445, 3444, 3446, 3447], 'You recovered Atal’ai tablets and followed Marvon’s clues in the temple’s lower chambers.',
          'Brohann asked you to return with tablets from inside. Marvon Rivetseeker sent you back by a second route of inquiry, through the Stone Circle and the statues that guarded the altar’s secret.'),
        chapter('The Essence of Eranikus', [3373], 'You placed Eranikus’s essence in the font inside the temple.',
          'After the confrontation with the Shade of Eranikus, you carried the dragon’s essence to the font. It was a trace of the green flight’s long watch over the sunken sanctuary.')
      ],
      ending('Guardians beneath the Water', 'The temple drew the Atal’ai and the green dragons for different reasons. The League’s tablets and the dragon’s essence show two sides of that history.'),
      ['ss-temple', 'ss-classic'], ['mosharu'],
      [person('brohann-caskbelly', 1, 'Brohann Caskbelly', 'The Explorers’ League contact in Stormwind.'),
        person('marvon-rivetseeker', 2, 'Marvon Rivetseeker', 'The archaeologist following the Stone Circle.')]),

    'uldaman-discs': story(
      'A missing party of explorers brought the League to a sealed chamber and a much older record.',
      [
        chapter('The Lost Dwarves', [2398, 2240], 'You found Baelog’s party and reached Uldaman’s hidden chamber.',
          'Prospector Stormpike sent you to find the dwarves missing in Uldaman. Baelog pointed you deeper into the ruin toward a chamber hidden from the excavation.'),
        chapter('The Discs of Norgannon', [2278, 2279, 2439], 'You heard the Lore Keeper and brought a copy of the discs back to Ironforge.',
          'Beyond the titan guardians, the Discs of Norgannon gave you access to the Lore Keeper. You took a copy of the record to High Explorer Magellas, who put the find in the hands of the League.')
      ],
      ending('A Record of the Makers', 'The Lore Keeper preserves a titan account of the earthen and the changes that befell them. Uldaman gives the League evidence about its own people’s origins.'),
      ['ba-lost', 'ba-discs'], ['badlands-excavation'],
      [person('prospector-stormpike', 1, 'Prospector Stormpike', 'The League’s contact in Ironforge.'),
        person('lore-keeper-norgannon', 2, 'Lore Keeper of Norgannon', 'The keeper who spoke for the records in the discs.')]),

    mosharu: story(
      'Yeh’kinya needed the words of the dead to begin his investigation into Hakkar.',
      [
        chapter('The Spirits and the Tablets', [3520, 3527], 'You helped Yeh’kinya question the screecher spirits and recovered the tablets of Mosh’aru.',
          'You called forth the spirits of Feralas’s screechers on Yeh’kinya’s behalf. Their lore led to two tablets held in Zul’Farrak. What the tablets said would take you from Tanaris to the Hinterlands.'),
        chapter('An Egg for the Avatar', [4787, 3528], 'You brought back the ancient egg and filled it at the Temple of Atal’Hakkar.',
          'You fetched the ancient egg from Jintha’Alor. Inside the Sunken Temple, the ritual drew out Hakkar’s avatar, and you used the egg to capture its essence for Yeh’kinya.')
      ],
      ending('The Vessel', 'Yeh’kinya was assembling the objects needed to call up Hakkar’s avatar. The trail from spirit to tablet to egg led directly into the worship the temple was built to conceal.'),
      ['ta-spirits', 'ta-egg', 'ss-avatar'], ['sunken-temple'],
      [person('yehkinya', 1, 'Yeh’kinya', 'The scholar who sent you after the prophecy and the egg.')]),
    sharpbeak: story(
      'The Wildhammer gryphon master wanted to know where the Witherbark had taken Sharpbeak.',
      [
        chapter('Empty Cages', [2988, 2989], 'You checked the Witherbark cages and searched the Altar of Zul.',
          'Gryphon Master Talonaxe sent you into the Witherbark settlements. You searched the cages and the altar, but the hunt for his missing gryphon had to go farther.'),
        chapter('The Divination', [2990, 2991, 2992], 'You recovered Nekrum’s medallion from Zul’Farrak and took it to Thadius Grimshade.',
          'Talonaxe put you in touch with Thadius Grimshade at Nethergarde. The medallion you brought back from Zul’Farrak let him perform a divination and find where Sharpbeak was held.')
      ],
      ending('A Lead to Jintha’Alor', 'The vision sets up the later rescue in the Hinterlands. This part of the route follows the evidence from the cages to the gryphon’s location.'),
      ['guide-sharpbeak'], ['mosharu'],
      [person('talonaxe', 1, 'Gryphon Master Talonaxe', 'The Wildhammer looking for Sharpbeak.'),
        person('thadius-grimshade', 2, 'Thadius Grimshade', 'The diviner at Nethergarde Keep.')]),

    feathermoon: story(
      'Shandris Feathermoon’s patrols had a new neighbor in the ruins of Solarsal.',
      [
        chapter('Signs at Solarsal', [2866, 2867, 3130], 'You confirmed the naga presence at Solarsal and reported it to Feathermoon.',
          'Shandris sent you to the old ruins to see what was happening there. Your report put Latronicus Moonspear to work against the Hatecrest naga.'),
        chapter('Lord Shalzaru’s Relic', [2869, 2870, 2871], 'You fought through the Hatecrest and delivered their lord’s relic to Vestia.',
          'You brought Latronicus evidence of the naga force, then confronted Lord Shalzaru and took the relic he guarded. Vestia Moonspear received it back at Feathermoon Stronghold.')
      ],
      ending('An Old Ruin on the Frontier', 'The naga occupation made Solarsal a current military threat for the Sentinels. Recovering the relic gave Vestia something she could study after the fighting.'),
      ['fe-naga'], ['missing-courier'],
      [person('shandris-feathermoon', 1, 'Shandris Feathermoon', 'The Sentinel commander at Feathermoon Stronghold.'),
        person('latronicus-moonspear', 1, 'Latronicus Moonspear', 'The officer who sent you against the Hatecrest.')]),

    'missing-courier': story(
      'A wrecked boat was the first clue in the disappearance of a Feathermoon courier.',
      [
        chapter('The Wreck', [4124, 4125, 4127, 4129, 4130], 'You found the wrecked boat and had its knife examined.',
          'Latronicus put you in touch with Ginro Hearthkindle, who pointed you toward the missing courier’s route. You found the wreck and brought back a knife that Quintis Jonespyre could read for clues. It led you toward the Woodpaw gnolls.'),
        chapter('The Writhing Deep', [4131, 4135, 4281, 4265], 'The gnolls’ packs led you to the hive, where you found Raschal alive.',
          'The Woodpaw’s belongings took you toward the Writhing Deep. You recovered a parcel meant for Thalanaar and found Raschal inside a silithid pod, then got him back to the stronghold.'),
        chapter('A Warning for Darnassus', [4266, 4267], 'You reported the rescue to Shandris and carried a warning to Darnassus.',
          'Shandris received word of the rescue and sent you to Gracina Spiritmight. By then, the mystery of one missing courier had shown how far the silithid had spread.')
      ],
      ending('Beyond the Woods', 'The hive was part of a threat showing up elsewhere in Kalimdor. Gracina also hears from the Gadgetzan surveyors following a separate silithid trail.'),
      ['guide-courier'], ['feathermoon', 'silithid-investigation'],
      [person('latronicus-moonspear', 1, 'Latronicus Moonspear', 'The officer who set the search in motion.'),
        person('ginro-hearthkindle', 1, 'Ginro Hearthkindle', 'The Feathermoon contact who pieced together the evidence.'),
        person('gracina-spiritmight', 3, 'Gracina Spiritmight', 'The Darnassus contact gathering reports on the silithid.')]),

    'silithid-investigation': story(
      'A water survey around Gadgetzan turned into an investigation of hives spreading across southern Kalimdor.',
      [
        chapter('Scrimshank’s Gear', [992, 82, 10, 110, 113, 162], 'You found Scrimshank’s gear and took word of the silithid to Darnassus.',
          'Fizzledowser’s water survey took you from the wells to the Noxious Lair. You recovered Scrimshank’s abandoned gear and brought insects to Pestlezugg for analysis. Fizzledowser then sent you to Gracina in Darnassus.'),
        chapter('The Gorishi Hive', [4493, 4496, 4507], 'You followed the Gorishi trail and took the queen’s brain back to Gadgetzan.',
          'Gracina sent you back to Pestlezugg. That led to the Gorishi in Un’Goro, where you took samples from the hive and eventually brought back the queen’s brain.'),
        chapter('Calm Before the Storm', [4508, 4510], 'You took the investigation’s findings back to Darnassus.',
          'Pestlezugg sent your findings to Gracina, who directed you to Idriana. The reports from remote hives had become a matter for the capital.')
      ],
      ending('Separate Hives, Shared Evidence', 'The survey crossed paths with reports from Feralas and Un’Goro. In Silithus, the Cenarion Circle was facing the hives directly.'),
      ['guide-silithid', 'si-hives'], ['missing-courier', 'southwind', 'twilight-lexicon'],
      [person('alchemist-pestlezugg', 1, 'Alchemist Pestlezugg', 'The Gadgetzan alchemist studying the specimens.'),
        person('gracina-spiritmight', 1, 'Gracina Spiritmight', 'The Darnassus contact gathering reports on the silithid.')]),

    noggenfogger: story(
      'Marin Noggenfogger tried to turn a cure for desert thirst into a recipe worth keeping.',
      [
        chapter('The Dew Gland', [2605, 2606], 'You brought Marin a dew gland and took his experiment to Sprinkle.',
          'You brought Marin Noggenfogger a dew gland from the thistleshrubs. He sent you on to Sprinkle to get help with how it tasted.'),
        chapter('Sprinkle’s Ingredient', [2641, 2661, 2662], 'Sprinkle’s violet tragan completed the recipe for Noggenfogger Elixir.',
          'Sprinkle’s recipe needed violet tragan from the Hinterlands. When you came back with it, the result went to Marin, who had an elixir ready for you to try.')
      ],
      ending('An Accident Worth Bottling', 'The finished elixir became a Gadgetzan specialty, with effects far beyond anything Marin needed to relieve his thirst.'),
      ['guide-noggenfogger'], [],
      [person('marin-noggenfogger', 1, 'Marin Noggenfogger', 'The goblin testing the dew gland recipe.'),
        person('sprinkle', 1, 'Sprinkle', 'The Gadgetzan resident who supplied the missing ingredient.')]),

    oox: story(
      'Distress beacons from three different zones all traced back to the same inventor.',
      [
        chapter('Three Beacons', [351, 485, 2766], 'You traced distress beacons to Oglethorpe’s missing homing robots.',
          'You found homing signals in Tanaris, the Hinterlands and Feralas. Each beacon led to a stranded model of the same robotic chicken.'),
        chapter('Three Escorts', [648, 836, 2767, 3721], 'You got the robots out and went back to their inventor in Booty Bay.',
          'You kept each robot moving until it reached the coast or the port. In Booty Bay, Oglethorpe Obnoticus recognized the service you had done his inventions and gave you a mechanical chicken of your own.')
      ],
      ending('The Inventor’s Collection', 'Each rescue was a local escort. Oglethorpe’s reward brought all three back together at the end.'),
      ['guide-oox'], [],
      [person('oglethorpe-obnoticus', 2, 'Oglethorpe Obnoticus', 'The inventor who built the three homing robots.')]),

    'torch-retribution': story(
      'A stranger above the Cauldron asked you to power a torch and turn it against the Dark Irons.',
      [
        chapter('Forging the Torch', [3441, 3442, 3443, 3452, 3453, 3454], 'You collected the materials Kalaran needed to make the Torch of Retribution.',
          'Kalaran Windblade sent you for elemental fire, golem oil, Dark Iron daggers and symbols of Ragnaros. You saw the pieces come together in the torch.'),
        chapter('The Sentry Fires', [3462, 3463, 3481], 'You lit the sentry braziers for Maltrake and saw who Kalaran served.',
          'Maltrake sent you to light the towers. When you returned, Kalaran revealed himself as a black dragon and left you a share of the hoard. His help against the Dark Irons had served the black dragonflight.'),
        chapter('A Taste of Flame', [4022, 4024], 'The proof from Kalaran’s hoard helped you deal with Cyrus Therepentous.',
          'You followed the black dragon connection to Cyrus in the Burning Steppes. His work sent you farther into Blackrock Depths, after Bael’Gar.')
      ],
      ending('A Dragon’s Reasons', 'Kalaran’s campaign made the Dark Irons a common enemy for a time. The reveal and the next meeting with Cyrus show whose interests the torch had served.'),
      ['sg-flame', 'guide-torch', 'guide-taste'], ['onyxia-alliance'],
      [person('kalaran-windblade', 1, 'Kalaran Windblade', 'The stranger who commissioned the torch.'),
        person('squire-maltrake', 2, 'Squire Maltrake', 'The man who sent you to light the sentry fires.')]),

    'rakh-likh': story(
      'A dead soldier had been waiting near the road through the Blasted Lands to tell his story.',
      [
        chapter('The Fallen Hero', [2783, 2801], 'You heard the fallen hero’s account of his command and the demon behind its fate.',
          'Ambassador Ardalan sent you to the Fallen Hero of the Horde. The ghost told you about the soldiers he had led and the bargains that had drawn them into the service of a demon.'),
        chapter('The Binding Stones', [2681, 2702, 2701, 3628], 'You broke the servants’ bindings, sought the old heroes’ aid and faced Rakh’likh.',
          'You dealt with the stones that held the demon’s servants, sought Corporal Splithoof and followed the trail to the confrontation with Rakh’likh. You brought the Fallen Hero the Defiler’s severed horn.')
      ],
      ending('What the Ghost Needed', 'The guide first brings you to hear the ghost’s account. The longer quest line lets you act on it and confront the demon responsible.'),
      ['bl-grace', 'bl-stones', 'bl-demon'], [],
      [person('fallen-hero', 1, 'Fallen Hero of the Horde', 'The dead commander who sought help against Rakh’likh.')]),

    'scourge-cauldrons': story(
      'At Chillwind Camp, the Alliance traced the Scourge’s plague to cauldrons set in the old farms.',
      [
        chapter('Felstone Field', [5092, 5215, 5216, 5217], 'You cleared a path and brought the first cauldron sample back to Chillwind Camp.',
          'Commander Valorfist sent you to High Priestess MacDonnell once you had cleared undead from the road. You took the key from the Felstone cauldron lord and returned to camp with what MacDonnell needed.'),
        chapter('The Other Farms', [5219, 5220, 5222, 5223, 5225, 5226, 5237], 'You investigated the other three cauldrons and reported back to Valorfist.',
          'You repeated the work at Dalson’s Tears, the Writhing Haunt and Gahrron’s Withering. After the last return to MacDonnell, Valorfist could close the operation.')
      ],
      ending('The Machinery of the Plague', 'The Scourge made the farms that once fed the region part of its plague operation. The families still at those farms have stories of their own.'),
      ['wp-cauldrons', 'wp-felstone'], ['janice-felstone', 'darrowshire'],
      [person('ashlam-valorfist', 1, 'Commander Ashlam Valorfist', 'The commander at Chillwind Camp.'),
        person('macdonnell', 1, 'High Priestess MacDonnell', 'The priestess investigating the Scourge cauldrons.')]),

    'janice-felstone': story(
      'A parcel from one of the plagued farms was still waiting to reach Stormwind.',
      [
        chapter('Janice’s Parcel', [5021, 5022, 5048], 'You carried Janice’s parcel to Stormwind and found Ol’ Emma.',
          'Janice’s errand took you from Felstone Field to Royal Factor Bathrilor in Stormwind. He sent you to Ol’ Emma, who remembered Janice and gave you something to carry back.'),
        chapter('Two Halves', [5050, 5051], 'You reunited the two halves of Janice’s good luck charm.',
          'You brought the charm back to Janice and recovered its other half from the farm. Bringing the pieces together gave her the closure the undelivered parcel had held up.')
      ],
      ending('A Family at Felstone', 'Janice’s story gives the ruined farm a family history alongside the military work at its cauldron.'),
      ['guide-janice'], ['scourge-cauldrons'],
      [person('janice-felstone', 1, 'Janice Felstone', 'The spirit waiting at her family’s farm.'),
        person('ol-emma', 1, 'Ol’ Emma', 'The person in Stormwind who knew Janice’s family.')]),

    jaedenar: story(
      'The Emerald Circle sent you after the fel power in Shadow Hold. Inside, you found someone who needed to get out.',
      [
        chapter('Water from a Corrupted Well', [5155, 5157, 5158, 5159], 'You took Jaedenar’s moonwell water to a shaman who could cleanse it.',
          'Greta Mosshoof asked you to investigate the cult and bring back moonwell water. You took it to Islen Waterseer, who prepared it for the next descent into Jaedenar.'),
        chapter('The Flames of Protection', [5165, 5242, 5156], 'You doused the braziers and went after Shadow Lord Fel’dan.',
          'You used the cleansed water to put out four braziers in Shadow Hold, then confronted Fel’dan and his allies. Outside the stronghold, Taronn Redfeather was checking the damage around Shatter Scar Vale.'),
        chapter('The Red Key', [5202, 5203, 5204, 5385], 'You freed Arko’narin and brought back word of Trey Lightforge’s fate.',
          'A red key led to Arko’narin’s cage. You protected her as she fought her way out, then returned for Trey Lightforge. After facing Rakaiah, you found Trey’s remains and took the news to Jessir Moonbow.')
      ],
      ending('What Shadow Hold Took', 'Breaking the cult’s protection and rescuing Arko’narin dealt with the same stronghold from different directions. Her story shows what its prisoners had endured.'),
      ['guide-jaedenar', 'guide-arkonarin', 'fw-classic'], ['winterfall'],
      [person('greta-mosshoof', 1, 'Greta Mosshoof', 'The Emerald Circle druid investigating Jaedenar.'),
        person('arkonarin', 3, 'Arko’narin', 'The captive who fought her way out of Shadow Hold.')]),

    maraudon: story(
      'Maraudon held both the remains of a broken family and the means to remember it.',
      [
        chapter('The Pariah and the Scepter', [7067, 7044, 7046], 'You recovered the centaur khans’ relics and helped Celebras restore his scepter.',
          'The Centaur Pariah sent you after the pieces of the Amulet of Union. Inside Maraudon, Cavindra told you about Celebras, whose own scepter had been broken. You carried its pieces to him and helped him put it back together.'),
        chapter('A Seed for Moonglade', [7065, 7066], 'After Theradras fell, you took Zaetar’s seed to Keeper Remulos.',
          'You faced Princess Theradras at the heart of the caverns. Zaetar’s spirit appeared afterward and entrusted you with a seed. You carried it to his brother Remulos in Moonglade.')
      ],
      ending('Zaetar’s Family', 'The centaur khans and Zaetar’s spirit tell different parts of Maraudon’s family history. The seed carried that history out of the caverns and back to Zaetar’s kin.'),
      ['de-scepter', 'de-seed'], [],
      [person('celebras', 1, 'Celebras', 'The keeper who restored the scepter.'),
        person('zaetar', 2, 'Zaetar', 'The spirit who entrusted you with the seed.')]),

    equinex: story(
      'A search through Darnassus’s archives gave Troyas a way to recover a relic in Feralas.',
      [
        chapter('A Borrowed History', [2939, 2940, 2941, 2944, 2943], 'You recovered the Feralas history and brought Daryn’s findings back to Troyas.',
          'Troyas Moonbreeze sent you to Daryn Lightwind for a copy of the history. Tracking down the borrowed material sent you first to Curgle and then to photograph Gammerita. You brought what Daryn learned back to Feralas.'),
        chapter('The Equinex Monolith', [2879, 2942], 'You charged the stave and recovered the Morrow Stone.',
          'Troyas sent you to the Ruins of Ravenwind. You brought the charged Stave of Equinex to the monolith, which gave up the Morrow Stone.')
      ],
      ending('The Archives and the Ruins', 'The archive supplied the clues that made the old night elf monument intelligible. Troyas could study the stone after you brought it out.'),
      ['guide-equinex'], ['feathermoon'],
      [person('troyas-moonbreeze', 1, 'Troyas Moonbreeze', 'The scholar looking for the Morrow Stone.'),
        person('daryn-lightwind', 1, 'Daryn Lightwind', 'The librarian who helped reconstruct the history.')]),

    'arcane-runes': story(
      'Tymor needed someone to take rubbings from the Highborne ruins on Azshara’s coast.',
      [
        chapter('Four Runes', [3448, 3449], 'You took four rune rubbings from the ruins of Eldarath.',
          'Historian Karnik handed the investigation over to Tymor. He sent you to the Ruins of Eldarath, where you took rubbings from four named runes.'),
        chapter('The Signal', [3450, 3461, 3451], 'Xiggs Fuselighter helped you send the rubbings back to Ironforge.',
          'The collection depended on a pilot. You worked with Xiggs Fuselighter and his signal so the rubbings could reach Tymor in Ironforge.')
      ],
      ending('A Record That Could Travel', 'The rubbings gave Tymor a record of the runes without removing the stones from Eldarath.'),
      ['guide-arcane-runes'], [],
      [person('tymor', 1, 'Tymor', 'The Ironforge scholar who commissioned the rubbings.'),
        person('xiggs-fuselighter', 2, 'Xiggs Fuselighter', 'The pilot who handled the pickup.')]),
    'alcaz-prison': story(
      'A report that Varian had washed ashore sent SI:7 from Stormwind to Theramore and on to a secret prison.',
      [
        chapter('Our Man in Theramore', [95194, 95196, 95198], 'You found Sully McCleary and took a guard’s place to learn what Theramore knew.',
          'Mathias Shaw sent you to Theramore, where Sully McCleary was following the story of a castaway who said he was Varian. You went to the tower and stood in for one of Jaina’s guards to learn what had happened to the man.'),
        chapter('Into Alcaz', [95262, 96381, 95263, 95264], 'You searched Alcaz Prison and carried a report of the king’s death back to SI:7.',
          'Sully sent you to the prison on Alcaz Island, where the naga had attacked. You found a report saying the king had been killed in an escape attempt. You took it to Sully, then carried the news to Shaw.'),
        chapter('The Other Prisoner', [96335, 96337], 'You helped the prisoner in iron chains and followed his directions to a trunk.',
          'You found another prisoner in Alcaz and recovered the key to his shackles. Mason Connery sent you after a trunk with something he valued more than its contents might suggest.')
      ],
      ending('What SI:7 Could Report', 'The prison report is what your investigation turned up at Alcaz. The quest leaves Varian’s wider story unresolved, much as the earlier inquiry stopped after Hendel’s arrest.'),
      ['guide-alcaz', 'guide-somber', 'guide-iron-chains'], ['missing-diplomat', 'onyxia-alliance'],
      [person('mathias-shaw', 1, 'Mathias Shaw', 'The head of SI:7, who sent you to Theramore.'),
        person('sully-mccleary', 1, 'Sully McCleary', 'The SI:7 agent in Theramore.'),
        person('mason-connery', 3, 'Mason Connery', 'The other prisoner you helped free.')]),

    'ungoro-pylons': story(
      'J.D. Collie wanted to know whether Un’Goro’s loose crystals and its great pylons were part of the same system.',
      [
        chapter('Four Colors', [4284], 'You brought Collie a set of Un’Goro’s power crystals.',
          'At Marshal’s Refuge, Collie asked you to bring crystals of four colors. They gave her a starting point for studying the standing pylons.'),
        chapter('North, East and West', [4285, 4287, 4288, 4321], 'You examined three pylons and brought the observations back to Collie.',
          'You visited the northern, eastern and western pylons and saw how the crystals responded. Collie drew the findings together and showed you how to use the structures.')
      ],
      ending('A Working Discovery', 'The trip turned scattered crystals into something you could use at all three pylons. It also left an open question about the people who first set them up.'),
      ['ug-crystals', 'ug-pylon'], ['linken'],
      [person('jd-collie', 1, 'J.D. Collie', 'The gnome at Marshal’s Refuge who studied the pylons.')]),

    linken: story(
      'A wrecked raft and a small pack led you to a traveler who could barely remember his own adventure.',
      [
        chapter('The Pack and the Potion', [3844, 3845, 3908, 3909], 'You traced the pack to Linken and sought Donova’s help with his memory.',
          'You found a compass, a map and a key in the pack and took them to Linken. His memory sent you to Donova Snowden in Winterspring, whose Videre Elixir opened an unusual line of inquiry.'),
        chapter('The Grave and the Sword', [3912, 3913, 3914, 3941, 3942], 'A conversation with the dead led to Linken’s sword and more help from Collie.',
          'The elixir let you speak to Gaeriyan at the graveyard. What you learned there led to Linken’s sword. Back in Un’Goro, J.D. Collie and then Eridan Bluewind helped work through what Linken could remember.'),
        chapter('The Golden Flame', [4084, 4005, 3961, 3962], 'You brought Linken the means to face Blazerunner and recovered the Golden Flame.',
          'You worked with Eridan to make the silver heart and obtain the totem of Aquementas. With the pieces in place, Linken sent you to face Blazerunner on Fire Plume Ridge.')
      ],
      ending('A Traveler’s Lost Story', 'The objects in the pack turned out to be the start of a story Linken needed help to reconstruct. The Golden Flame was the adventure he had been looking for.'),
      ['guide-linken', 'guide-blazerunner'], ['ungoro-pylons', 'winterfall'],
      [person('linken', 1, 'Linken', 'The traveler who had lost his memory.'),
        person('donova-snowden', 1, 'Donova Snowden', 'The traveler in Winterspring who knew about the elixir.'),
        person('jd-collie', 2, 'J.D. Collie', 'The gnome who helped Linken remember.')]),

    winterfall: story(
      'A flask of firewater gave Donova Snowden a lead on the Winterfall’s violence.',
      [
        chapter('From Firewater to Felwood', [5082, 5083, 5084, 5085, 5086], 'You followed the Winterfall firewater to a Deadwood cauldron and tested its corruption.',
          'Donova asked you to deal with the Winterfall raiders, then examined a flask of their firewater. The trail went back to a cauldron in Felwood. You brought her its strange residue and samples from the corrupted creatures nearby.'),
        chapter('The Runners and the Chief', [5087, 5121, 5123, 5128], 'You intercepted the runners and brought the high chief’s log out of Winterspring.',
          'You took a shipment from the Winterfall runners and went after their high chief. His written account gave Donova something she could pass on to Kelek Skykeeper.')
      ],
      ending('A Supply Line for Corruption', 'The runners connected trouble around Winterspring to the Deadwood in Felwood. The flask was the first clue that the two areas shared a problem.'),
      ['wi-threat', 'wi-firewater', 'wi-corruption'], ['jaedenar'],
      [person('donova-snowden', 1, 'Donova Snowden', 'The witness who traced the firewater.')]),

    'wildkin-of-elune': story(
      'Attacks near Everlook and strange feathers led to an investigation of Winterspring’s wildkin.',
      [
        chapter('Jaron’s Wagon', [6604, 4861, 4863, 4864], 'You followed the wreckage and brought Jaron’s belongings back.',
          'You followed the trail from Harlo to Jaron Stoneshaper. A damaged crate and the abandoned wagon helped you recover Jaron’s supplies and the blue-feathered amulet.'),
        chapter('Ranshalla’s Altar', [3661, 978, 979, 4901, 4902], 'You accompanied Ranshalla to Elune’s altar and brought the findings to Darnassus.',
          'Erelas studied the feathers and sent you to Ranshalla. You accompanied her through the wildkin’s territory to the Altar of Elune, then carried what you had learned back to Erelas and on to Fandral Staghelm.')
      ],
      ending('The Guardians', 'The account of the altar puts the wildkin in the history of night elf worship. The attacks near Everlook were only one way of encountering them.'),
      ['guide-wildkin'], ['winterfall'],
      [person('erelas-ambersky', 2, 'Erelas Ambersky', 'The scholar studying the wildkin’s feathers.'),
        person('ranshalla', 2, 'Ranshalla', 'The priestess who guided you to Elune’s altar.')]),

    'onyxia-alliance': story(
      'A dragonkin attack in the Burning Steppes brought Marshal Windsor’s evidence back to Stormwind.',
      [
        chapter('The True Masters', [4182, 4183, 4184, 4185, 4186, 4223, 4224],
          'You took the frontier report to Stormwind and learned why Maxwell wanted Marshal Windsor found.',
          'Helendis Riverhorn sent word of the dragonkin through Lakeshire to Stormwind. The request for help traveled back through Magistrate Solomon to Marshal Maxwell, who pointed you toward Windsor and a lead inside Blackrock Depths.'),
        chapter('The Marshal in the Cells', [4241, 4242, 4264, 4282, 4322],
          'You found Windsor, recovered his evidence and helped him escape Blackrock Depths.',
          'Windsor was still in a Dark Iron cell. A crumpled note gave him reason to reopen the case. You recovered his lost papers and helped him fight his way out of the prison.'),
        chapter('The Great Masquerade', [6402, 6403],
          'You walked with Windsor into Stormwind Keep, where Lady Prestor’s disguise fell.',
          'You met Windsor at Stormwind’s gates and followed him to the Keep. The confrontation revealed Lady Katrana Prestor as Onyxia. Windsor fell, and Bolvar was freed from the enchantment that had held him.'),
        chapter('The Dragon’s Eye', [6501, 6502, 7495, 7496],
          'You pursued the Drakefire Amulet and eventually brought proof of Onyxia’s defeat to Stormwind.',
          'The broken medallion sent you to Haleh in Winterspring. The blood of a black dragon champion gave her what she needed for the Drakefire Amulet. After facing Onyxia in her lair, you brought her head to Bolvar.')
      ],
      ending('Windsor’s Evidence', 'Windsor’s warning connects the dragonkin on Stormwind’s frontier to the power behind its court. The amulet takes the story from exposing Onyxia to entering her lair.'),
      ['bs-menace', 'bs-jail', 'guide-masquerade', 'ul-onyxia'], ['unsent-letter', 'missing-diplomat', 'alcaz-prison'],
      [person('marshal-windsor', 2, 'Marshal Windsor', 'The prisoner who carried the evidence against Lady Prestor.'),
        person('katrana-prestor', 3, 'Lady Katrana Prestor', 'The royal adviser whom Windsor exposed.'),
        person('haleh', 4, 'Haleh', 'The blue dragon who helped attune the amulet.')]),

    'princess-moira': story(
      'Magni believed his daughter was a captive in Blackrock Depths. Kharan Mighthammer had seen more of what happened.',
      [
        chapter('The Smoldering Ruins', [3702, 3701], 'You studied the old city and brought its relics to the royal historian.',
          'Royal Historian Archesonus sent you to the ruined city of Thaurissan to collect relics. The work led back to Ironforge and to Magni’s concern about his daughter.'),
        chapter('Kharan’s Tale', [4341, 4342, 4361], 'You heard Kharan’s account in Blackrock Depths and took it to King Magni.',
          'You found Kharan Mighthammer incarcerated in the Depths. His account of the attack and Moira’s capture gave Magni a reason to send you to the emperor’s chamber.'),
        chapter('Moira’s Answer', [4362, 4363], 'You defeated Dagran and took Moira’s response back to her father.',
          'You faced Emperor Dagran Thaurissan at Magni’s request. Moira survived the fight and made clear she had wanted a life with Dagran. You brought that answer back to Ironforge.')
      ],
      ending('The Rescue Magni Expected', 'Magni sent you in believing he knew why Moira stayed. Her answer exposed a rift between father and daughter that victory over the Dark Iron emperor could not resolve.'),
      ['guide-moira', 'clans'], [],
      [person('magni', 1, 'King Magni Bronzebeard', 'The king who asked you to bring his daughter home.'),
        person('moira-bronzebeard', 2, 'Princess Moira Bronzebeard', 'Magni’s daughter, who gave her own account of her marriage.')]),

    darrowshire: story(
      'A child in a ruined village asked you to find her doll. That errand opened a way back to the battle that killed her family.',
      [
        chapter('Pamela’s Doll', [5142, 5149, 5241, 5152, 5153], 'You put Pamela’s doll back together and found the relatives who remembered her father.',
          'You found Pamela Redpath among the ruins and recovered the pieces of her doll. Following her family’s trail took you to Carlin and Marlene. Joseph’s wedding ring then brought you to a historian called Chromie.'),
        chapter('The Annals and the Relics', [5211, 5154, 5210, 5168, 5181, 5206, 5941],
          'You gathered the records and relics Chromie needed to bring back the battle.',
          'You helped Carlin with the spirits of Darrowshire and recovered the annals for Chromie. The defenders’ belongings and relics of the Scourge carried details of the old battle back to her.'),
        chapter('The Battle Again', [5721], 'You fought through the memory of Darrowshire and returned to Pamela.',
          'Chromie gave you a way to enter the battle’s memory. You fought alongside the defenders and faced the corrupted Joseph Redpath, then went back to Pamela with her father’s spirit released.')
      ],
      ending('A Place for Joseph', 'The battle gives the Redpaths something that the letter of the old account could never provide. Joseph’s spirit could return to his daughter.'),
      ['ep-doll', 'ep-battle', 'ep-redpath'], ['scourge-cauldrons'],
      [person('pamela-redpath', 1, 'Pamela Redpath', 'The child waiting in Darrowshire.'),
        person('chromie', 1, 'Chromie', 'The historian who opened the way back into the battle.'),
        person('carlin-redpath', 1, 'Carlin Redpath', 'Pamela’s uncle, who helped recover the battle’s relics.')]),

    'tirion-fordring': story(
      'An exile by the river trusted you with memories he hoped would bring his son home.',
      [
        chapter('The Man at the River', [5542, 5543, 5544, 5742], 'After you helped Tirion survive in the Plaguelands, he told you why he lived in exile.',
          'You hunted the diseased animals around Tirion’s refuge. He told you how he lost his place in the Silver Hand and how his son Taelan came to hold rank in the Scarlet Crusade.'),
        chapter('Of Love and Family', [5781, 5845, 5846, 5848], 'You recovered the hammer, the mark of honor and the family portrait.',
          'Tirion asked you to recover objects that Taelan might recognize. You found the hammer and the symbol of lost honor. Artist Renfray told you where to seek the family portrait, which you brought back from Stratholme.'),
        chapter('The Road out of Hearthglen', [5862, 5944], 'You reached Taelan in disguise and tried to get him out of Hearthglen.',
          'Myranda’s disguise let you reach Taelan with the reminders of his family. He decided to leave the Crusade, but Isillien intercepted him. Tirion arrived too late to save his son.')
      ],
      ending('What Taelan Chose', 'The keepsakes changed Taelan’s mind. The last road out of Hearthglen made his choice public, and Tirion was left to reckon with what it cost.'),
      ['ep-family', 'wp-order'], ['darrowshire'],
      [person('tirion-fordring', 1, 'Tirion Fordring', 'The exiled paladin trying to reach his son.'),
        person('taelan-fordring', 1, 'Taelan Fordring', 'Tirion’s son and a highlord of the Scarlet Crusade.'),
        person('myranda', 3, 'Myranda the Hag', 'The illusionist who got you into Hearthglen.')]),

    blightcaller: story(
      'SI:7 had lost agents in the Eastern Plaguelands while following a name from the old Alliance.',
      [
        chapter('Honor the Dead', [6182, 6183, 6184], 'You heard the account of the lost agents and joined Flint Shadowmore in the Plaguelands.',
          'Bolvar sent you to Mathias Shaw. After hearing about the dead and paying your respects, you carried the investigation to Flint Shadowmore near the Plaguelands.'),
        chapter('The Blightcaller', [6185, 6186, 6187], 'You recovered the agents’ insignia, identified the Blightcaller and reported to Bolvar.',
          'You found the insignia of Rutger, Fredo and Turyen and uncovered Nathanos Blightcaller. Flint sent you back to Bolvar with the discovery, and the highlord eventually sent you against Nathanos himself.')
      ],
      ending('The Ranger of Marris Stead', 'The threat SI:7 uncovered was Nathanos, the former ranger of the Alliance who now served the Forsaken. His old home was still the place to find him.'),
      ['guide-blightcaller'], ['alcaz-prison'],
      [person('mathias-shaw', 1, 'Mathias Shaw', 'The head of SI:7, whose agents had been lost.'),
        person('flint-shadowmore', 1, 'Flint Shadowmore', 'The Alliance contact near the Plaguelands.'),
        person('nathanos', 2, 'Nathanos Blightcaller', 'The ranger uncovered during the investigation.')]),

    'twilight-lexicon': story(
      'The Cenarion Circle found objects in Silithus that only someone inside the Twilight’s Hammer knew how to read.',
      [
        chapter('The Deserter', [8284, 8285], 'You collected Twilight tablets and tracked down Hermit Ortell.',
          'Geologist Larksbane asked you to collect the fragments the Twilight cultists carried. She sent you to Ortell, a deserter who could help make sense of them.'),
        chapter('The Lexicon', [8279, 8287, 8323], 'You pieced together the lexicon and carried Ortell’s warning to Cenarion Hold.',
          'You brought Ortell the three chapters of the Twilight Lexicon. The work led him to send a warning to Commander Mar’alith. The hermit continued to study the cult’s encrypted texts.')
      ],
      ending('Beyond the Encampments', 'The fragments pointed to a purpose larger than holding camps in the desert. Ortell gave Cenarion Hold a way to understand what the cult was preparing.'),
      ['guide-lexicon', 'si-classic'], ['riverglades-twilight', 'southwind'],
      [person('hermit-ortell', 1, 'Hermit Ortell', 'The deserter who could read the cult’s records.')]),

    southwind: story(
      'The Cenarion Circle followed a trail from Moonglade to a ruined village in Silithus.',
      [
        chapter('The Village and the Tower', [6762, 1124, 1125, 1126],
          'You reached Layo Starstrike, confronted the spirits in Southwind and found a silithid object in the tower.',
          'Rabine Saturna sent you to Layo Starstrike in Silithus. You found the spirits of druids and sentinels at Southwind Village and brought back a strange object from the hive in its tower.'),
        chapter('Under the Chitin', [6844, 6845, 1185], 'You brought the evidence to Umber and helped uncover an older part of Silithus’s history.',
          'Layo sent you to Umber, the archivist. The object raised questions that went beyond the infestation in the village. You took the new finding back to Rabine.')
      ],
      ending('A Record under the Ruins', 'The tower set an infestation in the middle of a place the night elves already remembered. The Circle’s investigation brought the two histories together.'),
      ['guide-southwind', 'si-classic'], ['silithid-investigation', 'twilight-lexicon'],
      [person('layo-starstrike', 1, 'Layo Starstrike', 'The Cenarion Circle contact who sent you into Southwind.'),
        person('umber', 2, 'Umber', 'The archivist who interpreted the find.')]),

    'hyjal-hatchlings': story(
      'On the lower slopes of Hyjal, Ketharas was looking after the life that could still be saved.',
      [
        chapter('Seeds and Eggs', [94479, 95568, 95569, 93747, 93759],
          'You brought Ketharas untainted seeds, abandoned owl eggs and supplies from the mountain.',
          'A loose cog brought you to Ketharas. Among his requests were seeds that had escaped corruption and owl eggs left behind in old nests. He planned to hatch the eggs and release the birds when the slopes could support them.'),
        chapter('The Workshop and the Ancients', [96796, 95611, 90487],
          'You met Kaylaena at the workshop and followed Ketharas’s lead to Fraxinus.',
          'Your work took you to Kaylaena’s workshop and into the rites the caretakers still observed. Ketharas then sent you to Fraxinus, one of the ancients whose help the mountain needed.')
      ],
      ending('A Mountain That Could Recover', 'Ketharas was planning for Hyjal after the fighting. Keeping a generation of owls alive and saving untainted seeds left something to return to the slopes.'),
      ['guide-hatchlings', 'hy-forever'], ['hyjal-dying-god', 'hyjal-siege'],
      [person('ketharas', 1, 'Ketharas', 'The caretaker who took in the abandoned eggs.'),
        person('kaylaena-springwhisper', 2, 'Kaylaena Springwhisper', 'The engineer working on the lower slopes.')]),

    'hyjal-dying-god': story(
      'A dying Wild God left you a staff. Someone on Hyjal had learned how to take the power it could hold.',
      [
        chapter('The Staff and the Crow', [96321, 96131, 92612, 96209, 95006, 93773],
          'The staff led from Velician and the Curious Crow to a vision of stolen power.',
          'You found Velician dying beside the path and took the staff to the Curious Crow. Ketharas brought Moonglade into the search. There, Dendrite Starblaze and Orokai helped you see Ve’han Talongrasp’s part in stealing a Wild God’s power.'),
        chapter('Up the Mountain', [92171, 96930, 92500, 96931, 96939, 96964, 96978],
          'You took the crow’s lead up Hyjal and sought allies among the Wild Gods.',
          'Ketharas and the crow sent you to allies higher on Hyjal. You dealt with Skylord Omnuron and met Jereman, whose leads brought you to Marrosis, Renalard and Kala’th.'),
        chapter('Power for the Staff', [92317, 96957, 92335, 96971, 93617, 90647],
          'You collected what Hyjal’s guardians needed and brought the Staff of the Mountain to Tiala.',
          'You recovered a drop of stolen life and brought Renalard ashes from Azgalor’s remains. After following the guardians’ requests through the slopes, you took the Staff of the Mountain to Tiala Whitemane.'),
        chapter('Ve’han’s Fall', [92169, 92833, 93848],
          'You turned the staff on Ve’han, stripped away his stolen power and reported back to Ketharas.',
          'At Nordrassil Lodge, you used the staff to strip away the power protecting Ve’han. Tiala sent word of his defeat with you to Ketharas.')
      ],
      ending('The Blackthorne Pact', 'Ve’han’s defeat gave the Guardians of Hyjal time to shore up the summit. Tiala warned that his master, the Wild King, still threatened the Wild Gods.'),
      ['guide-dying-god', 'hy-ashes', 'guide-vehan'], ['hyjal-hatchlings', 'hyjal-siege'],
      [person('ketharas', 1, 'Ketharas', 'The caretaker who sought help from Moonglade.'),
        person('curious-crow', 1, 'Curious Crow', 'The bird Velician sent you to find.'),
        person('vehan-talongrasp', 1, 'Ve’han Talongrasp', 'The druid whose theft Orokai revealed.'),
        person('tiala-whitemane', 3, 'Tiala Whitemane', 'The guardian who helped turn the staff against Ve’han.')]),

    'hyjal-siege': story(
      'A fel chimaera ranged over Hyjal’s slopes. Kaylaena thought an old glaive thrower might give her a shot at it.',
      [
        chapter('Tools for the Defenders', [92008, 92533, 93407, 92009, 93127, 93547],
          'You brought materials up to Hyjal and helped its defenders prepare for the fighting.',
          'You arranged for Nami’s shipment to reach Kaylaena and helped Toron and Tiala collect equipment for their work. On the summit, Tiala was also organizing its defenses.'),
        chapter('The Drum on the Ridge', [92011, 92328, 92329, 93444],
          'You helped repair Kaylaena’s glaive thrower, drew Ghansurok into range and later brought back its heart.',
          'You scavenged parts and helped Kaylaena get the glaive thrower working. The drum brought Ghansurok within range, but the chimaera survived the encounter. Later, at Fayran’s request, you baited it with nightsaber meat and brought back its heart.')
      ],
      ending('Safer Skies', 'The shot on the ridge drove Ghansurok off for a time. The final hunt removed a threat to both Hyjal’s wildlife and those flying to the mountain.'),
      ['guide-drum', 'guide-ghansurok'], ['hyjal-dying-god'],
      [person('kaylaena-springwhisper', 1, 'Kaylaena Springwhisper', 'The engineer who restored the glaive thrower.'),
        person('tiala-whitemane', 1, 'Tiala Whitemane', 'One of the guardians preparing the summit defenses.')]),
  };

  const sections = [
    { title: '38–39 Riverglades', storyIds: ['sunnyglade', 'marshal-ryan', 'riverglades-twilight', 'sunken-temple'] },
    { title: '39–40 Alterac / Arathi', storyIds: ['alterac-syndicate', 'myzrael', 'new-plague', 'drowned-city', 'sunken-temple'] },
    { title: '40–41 Dustwallow Marsh / Razorfen Downs', storyIds: ['razorfen-downs', 'missing-diplomat'] },
    { title: '41–42 Badlands', storyIds: ['badlands-excavation', 'myzrael'] },
    { title: '42–44 Stranglethorn Vale / Swamp of Sorrows', storyIds: ['bloodsail', 'kurzen', 'drowned-city', 'welcome-to-the-jungle', 'cortello', 'alterac-syndicate'] },
    { title: '44–46 Riverglades / Krol’dok', storyIds: ['riverglades-twilight', 'marshal-ryan', 'sunnyglade', 'riverglades-privateers'] },
    { title: '46 Uldaman', storyIds: ['uldaman-discs', 'badlands-excavation'] },
    { title: '46–47 Tanaris / Zul\'Farrak', storyIds: ['mosharu', 'cortello', 'sharpbeak'] },
    { title: '47–48 Feralas', storyIds: ['missing-courier', 'feathermoon', 'equinex'] },
    { title: '48–49 Tanaris / Hinterlands', storyIds: ['sharpbeak', 'silithid-investigation', 'sunken-temple', 'noggenfogger', 'cortello'] },
    { title: '49–50 Tanaris / Un’Goro', storyIds: ['silithid-investigation', 'noggenfogger', 'linken', 'sunken-temple'] },
    { title: '50 Stranglethorn Vale', storyIds: ['bloodsail', 'oox', 'sunken-temple'] },
    { title: '50–51 Searing Gorge', storyIds: ['torch-retribution'] },
    { title: '51 Blasted Lands', storyIds: ['rakh-likh'] },
    { title: '51–52 Western Plaguelands', storyIds: ['scourge-cauldrons', 'janice-felstone', 'arcane-runes', 'sharpbeak'] },
    { title: '52 Felwood', storyIds: ['jaedenar', 'silithid-investigation', 'wildkin-of-elune'] },
    { title: '52–53 Feralas / Maraudon', storyIds: ['maraudon', 'equinex', 'linken'] },
    { title: '53 Azshara', storyIds: ['alcaz-prison', 'arcane-runes', 'jaedenar'] },
    { title: '53–54 Un’Goro Crater', storyIds: ['ungoro-pylons', 'silithid-investigation', 'noggenfogger'] },
    { title: '54–55 Felwood / Winterspring', storyIds: ['jaedenar', 'winterfall', 'linken', 'wildkin-of-elune'] },
    { title: '55–56 Winterspring', storyIds: ['winterfall', 'wildkin-of-elune'] },
    { title: '56–57 Burning Steppes / Blackrock Depths', storyIds: ['onyxia-alliance', 'princess-moira', 'alcaz-prison', 'sunken-temple', 'blightcaller', 'torch-retribution'] },
    { title: '57–59 Western / Eastern Plaguelands', storyIds: ['darrowshire', 'tirion-fordring', 'scourge-cauldrons', 'blightcaller', 'janice-felstone'] },
    { title: '59 Winterspring / Silithus part 1', storyIds: ['twilight-lexicon', 'southwind', 'winterfall', 'linken', 'silithid-investigation', 'mosharu', 'blightcaller'] },
    { title: '59–60 Winterspring / Silithus part 2', storyIds: ['southwind', 'silithid-investigation', 'linken', 'wildkin-of-elune'] },
    { title: 'Level 60 Mount Hyjal', storyIds: ['hyjal-dying-god', 'hyjal-hatchlings', 'hyjal-siege'] },
  ];

  root.ALLIANCE_DUNGEON_GUIDE = { sections, stories, sources };
})(globalThis);
