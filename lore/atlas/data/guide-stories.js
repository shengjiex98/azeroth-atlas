/* Story selections for the RestedXP Forever Alliance Dungeon Guide, in English and Simplified Chinese. */
(function (root) {
  'use strict';

  const L = (en, zh) => ({ en, zh });
  const chapter = (title, stepIds, recap, ...text) => ({ title, stepIds, recap, text });
  const ending = (title, ...text) => ({ title, text });
  const person = (id, chapter, name, role) => ({ id, chapter, name, role });
  const story = (hook, chapters, meaning, sourceIds, links = [], cast = []) =>
    ({ hook, chapters, meaning, sourceIds, links, cast });
  const quest = (id, title, note) => ({ title, url: 'https://www.wowhead.com/forever/quest=' + id, note });

  const sources = {
    'guide-sunnyglade': quest(96085, L('Upstream Contamination', '上游污染'), L('Sister Rowland traces the soldiers’ illness to contaminated water.', '罗兰修女查明，士兵的病因是受污染的水。')),
    'guide-ryan': quest(94893, L('Delivering Closure', '迟来的交代'), L('Brant sends Ryan’s crest to Abigail Lawson in Stormwind.', '布兰特把瑞恩的徽记送给暴风城的阿比盖尔·劳森。')),
    'guide-twilight-threat': quest(94894, L('The Twilight Threat', '暮光威胁'), L('Farholde’s appeal and Bolvar’s response.', '法霍德的求援与伯瓦尔的答复。')),
    'guide-eastsea': quest(95119, L('Unfriendly Competition', '恶性竞争'), L('The first of the wharfmaster’s quests against the Eastsea raiders.', '码头管理员委托你对付东海袭击者的第一个任务。')),
    'guide-myzrael': quest(656, L('Summoning the Princess', '召唤大地公主'), L('Theldurin’s instructions for returning Myzrael to her prison.', '塞尔杜林指点你如何把密斯莱尔重新关进牢狱。')),
    'guide-new-plague': quest(660, L('Hints of a New Plague?', '新的瘟疫？'), L('Kinelory’s investigation at Go’Shek Farm.', '基恩洛在格沙克农场的调查。')),
    'guide-perenolde': quest(543, L('The Perenolde Tiara', '匹瑞诺德王冠'), L('Count Ridgewell’s request for the Alterac heirloom.', '瑞治维尔伯爵托你寻找这件奥特兰克的传世之物。')),
    'guide-drowned': quest(95788, L('Magics of the Drowned City', '沉没之城的魔法'), L('Dibbs explains the connection to Kurzen and asks for fetishes from I’lalai.', '迪布斯说明此事与库尔森的关联，并请你收集伊拉莱神像。')),
    'guide-razorfen': quest(3525, L('Extinguishing the Idol', '封印神像'), L('Belnistrasz’s ritual at the idol in Razorfen Downs.', '奔尼斯特拉兹在剃刀高地的神像前举行仪式。')),
    'guide-badlands': quest(723, L('Prospect of Faith', '铁趾的遗愿'), L('Hammertoe sends the findings back to Prospector Ryedol.', '铁趾把发现送回给勘察员雷杜尔。')),
    'guide-bloodsail': quest(608, L('The Bloodsail Buccaneers', '血帆海盗'), L('Fleet Master Seahorn sends you to confront the Bloodsail commanders.', '舰队指挥官海角派你去对付血帆海盗的头目。')),
    'guide-kurzen': quest(202, L('Colonel Kurzen', '库尔森上校'), L('Lieutenant Doren asks you to go into Kurzen’s compound.', '多伦上尉请你攻入库尔森的营地。')),
    'guide-cortello': quest(626, L('Cortello’s Riddle', '科泰罗的谜题'), L('The final riddle and the location of Cortello’s treasure.', '最后一道谜题与科泰罗宝藏的所在。')),
    'guide-sharpbeak': quest(2992, L('The Divination', '占卜'), L('Thadius Grimshade uses Nekrum’s medallion in the search for Sharpbeak.', '萨迪斯·格希德借助耐克鲁姆的徽章寻找沙普比克。')),
    'guide-courier': quest(4265, L('Freed from the Hive', '逃离虫巢'), L('The silithid pod holding the missing courier.', '困住失踪信使的异种虫虫茧。')),
    'guide-silithid': quest(10, L('The Scrimshank Redemption', '谢申克的救赎'), L('The search for Scrimshank at the Tanaris hive.', '在塔纳利斯的虫巢里寻找谢申克。')),
    'guide-noggenfogger': quest(2662, L('Noggenfogger Elixir', '诺格弗格药剂'), L('Marin presents the mixture after Sprinkle supplies the secret ingredient.', '斯普琳科提供秘密佐料之后，马林拿出了调好的药剂。')),
    'guide-oox': quest(3721, L('An OOX of Your Own', '你自己的OOX'), L('Oglethorpe’s reward for retrieving the stranded homing robots.', '你找回受困的导航机器人后，奥格索普送上的谢礼。')),
    'guide-torch': quest(3481, L('Trinkets…', '打开箱子…'), L('The hoard left behind after the sentry towers are lit.', '点燃哨塔之后留下的财宝。')),
    'guide-taste': quest(4024, L('A Taste of Flame', '烈焰精华'), L('Cyrus asks for proof of Bael’Gar’s defeat.', '塞勒斯要你证明贝尔加已被击败。')),
    'guide-janice': quest(5051, L('Two Halves Become One', '两半合一'), L('What the two pieces of the good luck charm mean to Janice.', '两半好运护符对詹妮丝的意义。')),
    'guide-jaedenar': quest(5165, L('Dousing the Flames of Protection', '熄灭火焰'), L('Greta sends you back into Shadow Hold with the cleansed water.', '格雷塔让你带着净化过的水重返暗影堡。')),
    'guide-arkonarin': quest(5203, L('Rescue From Jaedenar', '逃出加德纳尔'), L('Arko’narin escapes Shadow Hold.', '亚科纳琳逃离暗影堡。')),
    'guide-equinex': quest(2879, L('The Stave of Equinex', '艾奎尼克斯法杖'), L('Troyas directs you to the old monolith in Feralas.', '特洛亚斯指引你前往菲拉斯的古老石碑。')),
    'guide-arcane-runes': quest(3449, L('Arcane Runes', '奥术符文'), L('Tymor commissions four rubbings from the Ruins of Eldarath.', '泰摩尔委托你从埃达拉斯废墟拓下四块符文。')),
    'guide-alcaz': quest(95194, L('Our Man in Theramore', '塞拉摩的内线'), L('Shaw’s report of a man claiming to be Varian.', '肖尔提到有人自称是瓦里安。')),
    'guide-somber': quest(95263, L('Somber News', '沉重的噩耗'), L('The report you carry from the prison to Sully.', '你从监狱带给萨利的报告。')),
    'guide-iron-chains': quest(96335, L('The Man in the Iron Chains', '铁链囚徒'), L('Alcaz’s other prisoner and the key to his shackles.', '奥卡兹的另一名囚犯，以及他镣铐的钥匙。')),
    'guide-linken': quest(3845, L('It’s a Secret to Everybody', '无人知晓的秘密'), L('The belongings in the pack recovered from the water.', '从水中捞起的背包里装着的物品。')),
    'guide-blazerunner': quest(3962, L('It’s Dangerous to Go Alone', '结伴而行'), L('Linken’s instructions for facing Blazerunner.', '林克告诉你如何对付火焰使者。')),
    'guide-wildkin': quest(4901, L('Guardians of the Altar', '祭坛守护者'), L('Ranshalla’s journey to the Altar of Elune.', '兰莎尔拉前往艾露恩祭坛的旅程。')),
    'guide-masquerade': quest(6403, L('The Great Masquerade', '潜藏者'), L('Windsor’s march and Bolvar’s account of the broken enchantment.', '温德索尔的行进，以及伯瓦尔对迷咒破除的讲述。')),
    'guide-moira': quest(4363, L('The Princess’s Surprise', '语出惊人的公主'), L('Moira’s response after Dagran dies.', '达格兰死后茉艾拉的回应。')),
    'guide-blightcaller': quest(6186, L('The Blightcaller Cometh', '凋零者'), L('Flint sends the discovery about Nathanos back to Bolvar.', '弗林特让你把有关纳萨诺斯的发现报告给伯瓦尔。')),
    'guide-lexicon': quest(8279, L('The Twilight Lexicon', '暮光词典'), L('Ortell asks for three chapters from the Twilight camps.', '奥泰尔请你从暮光营地取来三章词典。')),
    'guide-southwind': quest(1126, L('Hive in the Tower', '塔中之巢'), L('The silithid object inside the Southwind tower.', '南风村高塔里的异种虫物体。')),
    'guide-hatchlings': quest(95569, L('Hope for Hatchlings', '雏鸟的希望'), L('Ketharas gathers abandoned owl eggs to hatch in safety.', '凯萨拉斯收集被遗弃的猫头鹰蛋，要让它们平安孵化。')),
    'guide-dying-god': quest(96321, L('The Dying God', '垂死的神灵'), L('Velician entrusts the staff to a stranger on Hyjal.', '维利西安在海加尔山把法杖托付给一个陌生人。')),
    'guide-vehan': quest(92833, L('Ve’han’s Fall', '维罕之陨'), L('The staff breaks Ve’han’s protection at Nordrassil Lodge.', '法杖在诺达希尔小屋击破了维罕的防护。')),
    'guide-drum': quest(92329, L('Drum Up Trouble', '惹是生非'), L('Kaylaena tests her glaive thrower against Ghansurok.', '凯莱娜用投刃车向甘苏罗克试射。')),
    'guide-ghansurok': quest(93444, L('Bait the Beast', '诱杀野兽'), L('The final hunt for Ghansurok and why Fayran needs its heart.', '对甘苏罗克的最后一次猎杀，以及费兰为何需要它的心脏。'))
  };

  const stories = {
    sunnyglade: story(
      L('Sunnyglade was fighting on two fronts. The cult attacked from outside, and the wounded grew sicker in Farholde.', '阳光林地两面受敌：暮光教徒从外面来袭，伤员的病情则在法霍德日渐加重。'),
      [
        chapter(L('The Fields', '田野'), [94877, 95329, 96081, 96082], L('You drove the Twilight raiders out of the fields and helped tend the wounded.', '你把暮光袭击者赶出田野，又帮忙照料伤员。'),
          L('Demar Brant sent you to Sunnyglade after the Twilight’s Hammer attacked. You found Watcher Cornelius in the field, then brought cloth to Brother Lowley and helped him dress the soldiers’ wounds.', '暮光之锤来袭之后，德玛尔·布兰特派你前往阳光林地。你在田野里找到守望者科尼利厄斯，又给洛利修士送去布料，帮他为士兵包扎伤口。')),
        chapter(L('Water from Upstream', '上游来水'), [96083, 96084, 96085], L('You traced the soldiers’ illness to a creature upstream.', '你循着士兵的病因，在上游找到了一只死去的动物。'),
          L('Brother Lowley brought Sister Rowland in when the wounded grew ill. You drew a sample from the river and followed the contamination upstream. When you reported the rotting turtle you had found there, the sister understood what the soldiers had been drinking.', '伤员病倒后，洛利修士请来了罗兰修女。你从河里取了水样，又逆流而上追查污染的来源。当你说起在那里发现的腐烂海龟时，修女明白了士兵们喝下的是什么。')),
        chapter(L('What the Farm Kept', '农场留下的东西'), [94829, 94858], L('You helped Farmer Elbrim reckon with what survived the attack.', '你帮农夫埃尔布林面对袭击过后所剩的一切。'),
          L('Farmer Elbrim spoke about what the Twilight attack had cost him. A discarded doll and a damaged locket were among the things you could still bring back.', '农夫埃尔布林讲起暮光之锤的袭击让他失去了什么。你还能替他找回的，只有一个丢弃的玩偶、一只损坏的小金匣，以及寥寥几样东西。'))
      ],
      ending(L('Life after the Raid', '劫后的生活'), L('Saving the village meant dealing with the harm that remained when the raiders were gone. Farholde’s campaign against the cult continued on the western front.', '袭击者走后，留下的创伤仍要有人面对，这也是拯救村庄的一部分。在西部前线，法霍德与暮光教徒的战斗仍在继续。')),
      ['rg-farm', 'guide-sunnyglade'], ['riverglades-twilight'],
      [person('sister-rowland', 2, L('Sister Rowland', '罗兰修女'), L('Farholde’s chapel sister, who investigated the tainted water.', '法霍德礼拜堂的修女，查明了河水受污染的真相。')),
        person('farmer-elbrim', 3, L('Farmer Elbrim', '农夫埃尔布林'), L('A Sunnyglade farmer who lost his family in the attack.', '阳光林地的农夫，在袭击中失去了家人。'))]),

    'marshal-ryan': story(
      L('A field log gave Farholde a chance to find a missing marshal.', '一本战地日志，让法霍德有了寻找失踪治安官的机会。'),
      [
        chapter(L('The Field Log', '战地日志'), [94885, 94887], L('A field log sent you to look for Marshal Ryan.', '一本战地日志让你踏上寻找治安官瑞恩的路。'),
          L('You took a field marshal’s log to Demar Brant, who sent you looking for its owner. You reached Marshal Ryan, but by then he had only one request left to make.', '你把一本元帅的日志交给德玛尔·布兰特，他随即派你去寻找日志的主人。你找到了治安官瑞恩，可那时他只剩下最后一个请求。')),
        chapter(L('A Crest for Stormwind', '送往暴风城的徽记'), [94892, 94893], L('You carried Ryan’s crest and the news of his death to Stormwind.', '你把瑞恩的徽记和他的死讯带到了暴风城。'),
          L('You brought Ryan’s dying wish back to Brant, who entrusted you with the marshal’s crest. In Cathedral Square, Abigail Lawson told you how Ryan’s loss in the orc invasion hardened into a vendetta. The two had parted over his refusal to leave.', '你把瑞恩的遗愿带给布兰特，布兰特将他的徽记托付给你。在教堂广场，阿比盖尔·劳森告诉你，瑞恩在兽人入侵中失去的一切如何渐渐化作复仇的执念。他不肯离开，两人因此分手。'))
      ],
      ending(L('Ryan’s War', '瑞恩的战争'), L('The crest let Abigail hear how Ryan died. Her account of why he stayed helps explain the estrangement between Farholde and Stormwind.', '这枚徽记让阿比盖尔得知了瑞恩的死。她讲起瑞恩为何留下，也让人明白法霍德与暴风城为何日渐疏远。')),
      ['guide-ryan', 'rg-settlements'], ['riverglades-twilight'],
      [person('demar-brant', 1, L('Demar Brant', '德玛尔·布兰特'), L('Knight Commander of Farholde.', '法霍德的骑士指挥官。')),
        person('abigail-lawson', 2, L('Abigail Lawson', '阿比盖尔·劳森'), L('Ryan’s estranged betrothed, in Stormwind.', '瑞恩昔日的未婚妻，两人早已疏远，如今住在暴风城。'))]),

    'riverglades-twilight': story(
      L('Farholde’s war with the Horde was already straining the keep when the Twilight’s Hammer opened another front.', '与部落的战争已让法霍德不堪重负，暮光之锤又开辟了另一条战线。'),
      [
        chapter(L('The Western Front', '西部前线'), [94879, 94886, 94888, 94889, 96015], L('You collected the cult’s writings and joined Riftan on the western front.', '你收集了暮光教徒的文稿，并到西部前线与里夫坦会合。'),
          L('Ashe Amberhall asked for the pages the cultists carried. Demar Brant sent you on to Sergeant Riftan, whose soldiers were fighting the Twilight’s Hammer and its ogre laborers around Krol’dok.', '艾什·安伯霍尔想要教徒随身携带的书页。德玛尔·布兰特又派你去找里夫坦中士，他的士兵正在克罗多克一带与暮光之锤及其食人魔劳工交战。')),
        chapter(L('Evidence for Stormwind', '呈给暴风城的证据'), [94890, 94891, 94983, 94894], L('You took evidence of Kilgar’s defeat to Farholde and then Stormwind.', '你把击败基尔加的证据先后送到法霍德和暴风城。'),
          L('Riftan sent you after Kilgar. You carried the news back to Farholde along with evidence from the cult. Brant used the victory to make another appeal to Stormwind, which you delivered to Bolvar Fordragon.', '里夫坦派你去取基尔加的性命。你带着捷报和从教徒身上搜来的证据返回法霍德。布兰特借这场胜利再次向暴风城求援，由你把信送到伯瓦尔·弗塔根手中。')),
        chapter(L('What the Stronghold Held', '要塞里的东西'), [94997, 94998, 94982], L('You brought word of the lingering magic back and recovered the Eye of Mugg.', '你带回了残留魔法的消息，并夺回了莫格之眼。'),
          L('The fighting left magical traces for Amberhall and Melanie Sable to investigate. Brant also sent you after the Eye of Mugg in Krol’dok Stronghold.', '战斗留下了魔法的痕迹，等着安伯霍尔和梅兰妮·萨布尔去研究。布兰特还派你潜入克罗多克要塞，寻找莫格之眼。'))
      ],
      ending(L('Two Fronts', '两条战线'), L('Bolvar acknowledged the danger and said Stormwind lacked the resources to support Brant’s campaign. Farholde still had to hold the Riverglades with its own forces.', '伯瓦尔承认威胁确实存在，但表示暴风城抽不出力量支援布兰特。法霍德仍得靠自己的兵力守住河林。')),
      ['guide-twilight-threat', 'rg-stronghold'], ['sunnyglade', 'marshal-ryan', 'twilight-lexicon'],
      [person('ashe-amberhall', 1, L('Ashe Amberhall', '艾什·安伯霍尔'), L('The Farholde mage studying the cult’s evidence.', '法霍德的法师，负责研究教徒留下的证据。')),
        person('demar-brant', 1, L('Demar Brant', '德玛尔·布兰特'), L('Knight Commander of Farholde.', '法霍德的骑士指挥官。')),
        person('sergeant-riftan', 1, L('Sergeant Riftan', '里夫坦中士'), L('The officer commanding the western front.', '西部前线的指挥官。'))]),

    'riverglades-privateers': story(
      L('The Eastsea crews tried to push the Steamwheedle traders off the Riverglades waterfront.', '东海海盗想把热砂港的商人赶出河林的码头。'),
      [
        chapter(L('Pressure on the Port', '港口告急'), [95119, 95122, 95123], L('You hit the Eastsea crews and their powder supplies for Wharfmaster Whizzbuzz.', '你替码头管理员维兹巴兹打击东海海盗，破坏他们的火药。'),
          L('At Powderfuse Port, Wharfmaster Whizzbuzz sent you against the Eastsea buccaneers. As the raids widened, you sabotaged the powder kegs the pirates relied on.', '在爆破引线港，码头管理员维兹巴兹派你去对付东海海盗。袭击范围扩大后，你又炸毁了海盗赖以作战的火药桶。')),
        chapter(L('The Admiral', '海军上将'), [95124, 95165], L('You brought back Admiral Lamora’s loot and saw the Eastsea campaign through.', '你带回拉莫拉海军上将的战利品，与东海海盗的较量也就此了结。'),
          L('You went after Admiral Lamora and returned with the loot. Whizzbuzz could see off the crews that had moved against his port.', '你找到拉莫拉海军上将，带着战利品归来。维兹巴兹终于可以把觊觎港口的海盗打发走了。'))
      ],
      ending(L('Who Controls the Docks', '码头归谁'), L('The wharfmaster defended a shipping route that linked the Riverglades to Tanaris. Control of the port mattered far beyond its piers.', '码头管理员守住的，是连接河林与塔纳利斯的航线。这座港口的归属，影响远不止几座栈桥。')),
      ['guide-eastsea', 'rg-settlements'], ['bloodsail'],
      [person('wharfmaster-whizzbuzz', 1, L('Wharfmaster Whizzbuzz', '码头管理员维兹巴兹'), L('The Steamwheedle official protecting Powderfuse Port.', '保护爆破引线港的热砂港官员。'))]),

    myzrael: story(
      L('A voice in a crystal asked you to free a princess from beneath the Arathi Highlands.', '水晶里传出的声音请求你，救出被困在阿拉希高地地下的公主。'),
      [
        chapter(L('The Binding Stones', '禁锢之石'), [635, 642, 651, 652], L('You gathered the elemental keys and broke the keystone of Myzrael’s prison.', '你收集元素钥匙，打破了禁锢密斯莱尔的钥匙之石。'),
          L('The shards spoke with Myzrael’s voice. At her urging, you took keys from the elementals guarding the binding stones and recovered the Rod of Order. You had already weakened the prison by the time you were sent to find her allies.', '水晶碎块里响起密斯莱尔的声音。在她的催促下，你从守护禁锢之石的元素手中夺来钥匙，又找回了秩序魔棒。等你奉命去寻找她的盟友时，牢狱的封印已被你削弱。')),
        chapter(L('A Prison with a Purpose', '牢狱的用意'), [653, 687, 692, 656], L('Theldurin’s fragments revealed why Myzrael was bound and how to bind her again.', '塞尔杜林的卷轴碎片说明了密斯莱尔为何被禁锢，又该如何重新束缚她。'),
          L('Gerrig Bonegrip sent you to Theldurin in the Badlands. The scroll fragments he had you recover told a different story from the one you heard in Arathi. You returned to the shards, summoned Myzrael and defeated her so she could be bound again.', '葛利·硬骨让你去荒芜之地找塞尔杜林。他要你寻回的卷轴碎片，讲的却是另一个故事，与你在阿拉希听到的全然不同。你回到水晶碎块旁，召唤出密斯莱尔并将她击败，使她重新受到禁锢。'))
      ],
      ending(L('The Second Binding', '第二次禁锢'), L('The elementals you overcame had been keeping Myzrael imprisoned. The last quest returns you to the same shards with a very different purpose.', '被你打倒的元素，原本正是看守密斯莱尔的狱卒。最后一个任务让你回到同样的水晶碎块前，目的却已截然不同。')),
      ['guide-myzrael'], [],
      [person('myzrael', 1, L('Myzrael', '密斯莱尔'), L('The elemental princess who spoke through the crystal.', '借水晶说话的元素公主。')),
        person('theldurin', 2, L('Theldurin the Lost', '迷失者塞尔杜林'), L('The Badlands hermit who helped you read the fragments.', '隐居荒芜之地的人，帮你解读了卷轴碎片。'))]),

    'new-plague': story(
      L('Two Alliance scouts were trying to learn what the Forsaken were making at Go’Shek Farm.', '两名联盟斥候正设法查明，被遗忘者究竟在格沙克农场制造什么。'),
      [
        chapter(L('A Sealed Folder', '密封的信件'), [659, 658, 657], L('You recovered a courier’s sealed folder and met Kinelory.', '你夺来信使携带的密封信件，并见到了基恩洛。'),
          L('Phin Odelic sent you to Quae in Arathi. The information she needed was in a sealed folder carried by a Forsaken courier. After you brought it back, she put you in touch with Kinelory.', '费恩·奥德利克让你去阿拉希找奎艾。她需要的情报装在一封密封的信件里，由一名被遗忘者信使随身携带。你把信件带回来后，她让你与基恩洛接头。')),
        chapter(L('Inside Go’Shek Farm', '潜入格沙克农场'), [660, 661], L('You kept Kinelory alive during her investigation and took the report to Southshore.', '基恩洛调查期间，你护她周全，随后把报告送往南海镇。'),
          L('You guarded Kinelory as she investigated the farm. Quae sent you back to Southshore with what the scouts had learned, giving Odelic evidence he could pass on.', '基恩洛调查农场时，由你负责保护。奎艾让你把斥候的发现带回南海镇，奥德利克因此有了可以上报的证据。'))
      ],
      ending(L('A Warning from Arathi', '来自阿拉希的警告'), L('The investigation catches an early glimpse of Forsaken plague research, through the work of scouts who can report only what they find at the farm.', '这次调查让人早早窥见了被遗忘者的瘟疫研究。斥候能上报的，也只有他们在农场里亲眼所见的东西。')),
      ['guide-new-plague', 'ti-plague'], [],
      [person('quae', 1, L('Quae', '奎艾'), L('The scout running the investigation.', '主持调查的斥候。')),
        person('kinelory', 1, L('Kinelory', '基恩洛'), L('The scout who went into Go’Shek Farm.', '潜入格沙克农场的斥候。'))]),

    'alterac-syndicate': story(
      L('Southshore was contending with the heirs of a fallen kingdom and what they left behind.', '南海镇要对付的，是一个覆灭王国的后裔，以及他们留下的种种麻烦。'),
      [
        chapter(L('Contracts and Signets', '契约与印戒'), [522, 523, 510, 512], L('You took an assassin’s contract to Maleb and confronted the Syndicate nobles.', '你把刺客的契约交给马雷布，又去对付辛迪加的贵族。'),
          L('You took an assassin’s contract and the Syndicate’s plans to Magistrate Maleb. He wanted Baron Vardus dealt with and the nobles’ signet rings recovered. Those rings still carried the standing of families from the old kingdom.', '你把刺客的契约和辛迪加的计划交给马雷布镇长。他要除掉瓦杜斯男爵，还要收回那些贵族的徽记之戒。那些戒指，仍象征着旧王国各大家族的地位。')),
        chapter(L('The Dark Council', '黑暗议会'), [511, 514, 525, 537, 551, 554], L('You followed the Syndicate papers between Southshore and Ironforge and went after Nagaz.', '你带着辛迪加的信件往返于南海镇和铁炉堡之间，随后去追杀纳伽兹。'),
          L('Loremaster Dibbs and Prospector Stormpike helped make sense of the letters. Maleb’s trail led to Nagaz and the Argus Shadow Mages. Another enchanted parchment went to Stormpike for deciphering.', '博学者迪布斯和勘察员雷矛帮忙解读了信件。马雷布追查的线索最终指向纳伽兹和暗影大法师。另一张附有魔法的羊皮纸，也送到雷矛那里破译。')),
        chapter(L('The Perenolde Tiara', '匹瑞诺德王冠'), [543], L('You recovered the Perenolde tiara from the ogre-held ruins.', '你从食人魔占据的废墟里找回了匹瑞诺德王冠。'),
          L('Count Remington Ridgewell sent you into Alterac’s ruins for a piece of the old royal regalia. The ogres held the place where a king’s family had once ruled.', '雷明顿·瑞治维尔伯爵托你进入奥特兰克的废墟，寻找昔日王室的一件宝物。王族曾经统治的地方，如今已落入食人魔之手。'))
      ],
      ending(L('The Kingdom’s Remains', '王国的残迹'), L('The same ruins hold pieces of several different stories. The Syndicate still acts in the name of old interests while collectors in Stormwind look for what survived the kingdom itself.', '同一片废墟里，藏着好几个故事的碎片。辛迪加仍打着旧日家族的旗号行事，暴风城的收藏家则在寻找王国留下的遗物。')),
      ['al-plans', 'al-rings', 'al-kingdom', 'guide-perenolde'], [],
      [person('henry-maleb', 1, L('Magistrate Henry Maleb', '赫尼·马雷布镇长'), L('Southshore’s magistrate.', '南海镇的镇长。')),
        person('loremaster-dibbs', 2, L('Loremaster Dibbs', '博学者迪布斯'), L('The Southshore scholar who took the encrypted letter.', '南海镇的学者，接手了那封密文信件。'))]),

    'drowned-city': story(
      L('Rumors of a sunken troll city led scholars and smugglers to the same ruins.', '传闻有一座沉没的巨魔城市，学者和走私者都为它来到了同一片废墟。'),
      [
        chapter(L('The Tablets and Fetishes', '石板与神像'), [95787, 95799, 95788, 95798], L('You brought the tablets and fetishes of I’lalai back to Loremaster Dibbs.', '你把伊拉莱的石板拓文和神像带给博学者迪布斯。'),
          L('Dibbs wanted four tablets from I’lalai and fetishes he could compare with the ones Brother Nimetz had sent him. You brought back both kinds of evidence. The tablets went toward the Explorers’ League, while the magical findings reached Abra Cadabra.', '迪布斯想得到伊拉莱的四块石板，还想要一批神像，好与尼麦兹修士寄来的神像比对。这两样证据你都带了回来。石板的内容送往探险者协会，有关魔法的发现则交给了安布拉·卡达布拉。')),
        chapter(L('The Saltseers', '盐水先知'), [95789, 95791], L('You followed Krazek’s lead to voodoo artifacts and Captain Dreadrise.', '你循着克拉兹克的线索，找到巫毒神器和德雷德莱斯船长。'),
          L('Krazek in Booty Bay had a different interest in the drowned city. You collected voodoo-infused artifacts for him and confronted Captain Dreadrise and his Saltseer coroner.', '藏宝海湾的克拉兹克对沉没之城另有所图。你替他收集了注入巫毒的神器，又与德雷德莱斯船长及其手下的盐水先知验尸官交手。'))
      ],
      ending(L('A Lead from Kurzen', '库尔森留下的线索'), L('Dibbs doubted that the Skullsplitter fetishes directly caused Kurzen’s condition. The magic behind I’lalai’s return gave him another avenue to investigate.', '迪布斯认为，库尔森的异状未必由劈颅巨魔的神像直接造成。伊拉莱重现于世，其背后的魔法给了他另一条追查的线索。')),
      ['guide-drowned'], ['kurzen'],
      [person('loremaster-dibbs', 1, L('Loremaster Dibbs', '博学者迪布斯'), L('The scholar comparing the jungle fetishes with finds from I’lalai.', '将丛林中的神像与伊拉莱出土之物相互比对的学者。')),
        person('krazek', 2, L('Krazek', '克拉兹克'), L('A Booty Bay contact with his own interest in the ruins.', '藏宝海湾的联络人，对这片废墟另有打算。'))]),

    'razorfen-downs': story(
      L('Death’s Head cultists and the Scourge were entrenched among the quilboar of Razorfen Downs.', '亡首教徒与天灾军团已在剃刀高地的野猪人之中扎下了根。'),
      [
        chapter(L('The Idol', '神像'), [6626, 3523, 3525], L('You fought through the Downs and protected Belnistrasz while he disabled the idol.', '你杀进剃刀高地，在奔尼斯特拉兹封印神像时保护他。'),
          L('Myriam Moonsinger sent you against the forces around the Downs. Farther in, you met Belnistrasz and held off attackers while he completed the ritual at the idol.', '麦雷姆·月歌派你对付盘踞在剃刀高地一带的敌人。再往深处走，你遇见了奔尼斯特拉兹，并在他对神像举行仪式时挡住了来犯之敌。')),
        chapter(L('The Coldbringer', '寒冰之王'), [3636], L('You faced Amnennar the Coldbringer for Archbishop Benedictus.', '你受大主教本尼迪塔斯之托，直面寒冰之王亚门纳尔。'),
          L('Benedictus had sent you to bring Light into the Downs. The trail ended with Amnennar, the lich at the heart of the Scourge presence there.', '本尼迪塔斯要你把圣光带进剃刀高地。这条路的尽头是巫妖亚门纳尔，当地天灾势力的核心。'))
      ],
      ending(L('The Scourge in the Barrens', '贫瘠之地的天灾'), L('Razorfen Downs shows the Scourge taking root far from Lordaeron. Stopping the idol and destroying Amnennar dealt with two parts of the infestation.', '剃刀高地表明，天灾军团已在远离洛丹伦的地方扎根。封印神像和消灭亚门纳尔，解决了这场祸患的两个部分。')),
      ['guide-razorfen'], ['scourge-cauldrons'],
      [person('belnistrasz', 1, L('Belnistrasz', '奔尼斯特拉兹'), L('The prisoner who knew how to shut down the idol.', '知道如何封印神像的囚徒。'))]),

    'badlands-excavation': story(
      L('The Explorers’ League sent you looking for people whose work had brought them too close to Uldaman.', '探险者协会派你去寻找几个人，他们的工作让他们离奥达曼太近了。'),
      [
        chapter(L('Agmond’s Expedition', '阿戈莫德的考察队'), [707, 738, 739, 704], L('You tracked Agmond’s expedition and recovered the urn Ironband sent him to find.', '你追寻阿戈莫德考察队的下落，又找回了铁环派他去找的石罐。'),
          L('Stormpike sent you to Prospector Ironband. You found Agmond’s remains, fought Murdaloc and the Stonevault troggs, and later recovered the carved urn from Uldaman.', '雷矛让你去找勘察员铁环。你找到了阿戈莫德的遗骸，与莫达洛克和石窟穴居人交战，后来又从奥达曼取回了雕纹石罐。')),
        chapter(L('A Crumpled Map', '弄皱的地图'), [720, 721, 722, 723], L('A map led you to Hammertoe Grez and a warning from inside Uldaman.', '一张地图把你引向铁趾格雷兹，也带来了奥达曼深处的警告。'),
          L('Prospector Ryedol saw hope for Hammertoe in a crumpled map. You found the missing dwarf inside Uldaman and brought him his amulet. What he had learned sent you back to Ryedol.', '勘察员雷杜尔从一张弄皱的地图里看到了铁趾生还的希望。你在奥达曼找到了这名失踪的矮人，把护符带给了他。他查到的事情，又让你回到雷杜尔身边。')),
        chapter(L('The Warning Reaches Ironforge', '警告传到铁炉堡'), [724, 725, 726], L('You carried Hammertoe’s warning from the excavation to the authorities in Ironforge.', '你把铁趾的警告从挖掘场带给铁炉堡的主事者。'),
          L('Ryedol sent you to Historian Karnik, who brought Advisor Belgrum into the matter. What had happened at the dig now concerned people well beyond the Explorers’ League camp.', '雷杜尔让你去找史学家卡尼克，卡尼克又请来了顾问贝尔格拉姆。挖掘场里发生的事，已不再只是探险者协会营地自己的问题。'))
      ],
      ending(L('Two Lost Prospectors', '两名失踪的勘察员'), L('Agmond’s fate and Hammertoe’s warning frame Uldaman from the excavators’ side. The troggs and the dangers beneath the dig were immediate problems for the people opening it up.', '阿戈莫德的命运与铁趾的警告，从挖掘者的角度讲述了奥达曼。对打开这座遗迹的人来说，穴居人和地下的危险就是眼前的麻烦。')),
      ['guide-badlands', 'ba-lost'], ['uldaman-discs'],
      [person('prospector-stormpike', 1, L('Prospector Stormpike', '勘察员塔伯斯·雷矛'), L('The League’s contact in Ironforge.', '探险者协会在铁炉堡的联络人。')),
        person('hammertoe-grez', 2, L('Hammertoe Grez', '铁趾格雷兹'), L('The prospector missing inside Uldaman.', '在奥达曼失踪的勘察员。'))]),

    bloodsail: story(
      L('Booty Bay’s lookouts caught sight of a rival fleet preparing to close in.', '藏宝海湾的哨兵发现，一支敌对的舰队正准备逼近。'),
      [
        chapter(L('The Correspondence', '往来信件'), [595, 597, 576, 587, 599], L('You brought news of the Bloodsail plans back to Booty Bay.', '你把血帆海盗的计划报告给藏宝海湾。'),
          L('First Mate Crazz sent you to look at the Bloodsail camp outside town. The correspondence you found moved the matter up to Fleet Master Seahorn. Dizzy One-Eye and Deeg had reasons of their own to send you after the crew.', '大副克拉兹派你去查看城外的血帆海盗营地。你找到的信件让此事上报到了舰队指挥官海角那里。独眼迪兹和迪格也各有理由，要你去对付这伙海盗。')),
        chapter(L('The Fleet', '舰队'), [604, 608], L('You seized the charts and orders, then went after the fleet’s commanders.', '你夺取了海图和命令，随后去追击舰队的头目。'),
          L('Seahorn sent you back for the Bloodsail charts and orders. You took the fight to the ships and faced Captains Stillwater and Keelhaul and Fleet Master Firallon.', '海角派你再去夺取血帆海图和计划书。你一路杀上海盗船，与斯蒂沃特船长、尼哈鲁船长和舰队指挥官菲尔拉伦正面交锋。'))
      ],
      ending(L('Booty Bay’s Defense', '保卫藏宝海湾'), L('The correspondence, charts and commanders tell the arc of a threatened port preparing its response. The same ships also carried Cortello’s first clue.', '从信件、海图到海盗头目，这个故事讲述了一座受到威胁的港口如何备战。科泰罗的第一条线索，也藏在这些船上。')),
      ['guide-bloodsail'], ['cortello', 'riverglades-privateers'],
      [person('fleet-master-seahorn', 1, L('Fleet Master Seahorn', '舰队指挥官海角'), L('Booty Bay’s commander against the Bloodsail fleet.', '藏宝海湾迎战血帆舰队的指挥官。'))]),

    kurzen: story(
      L('At the Rebel Camp, Stormwind soldiers were trying to understand what had happened to their colonel.', '反抗军营地里的暴风城士兵，正想弄清他们的上校究竟出了什么事。'),
      [
        chapter(L('The Rebel Camp', '反抗军营地'), [203, 204, 205], L('You helped the rebels and brought Brother Nimetz material to study.', '你协助反抗军，又为尼麦兹修士带回了研究材料。'),
          L('Sergeant Yohwa sent you against Kurzen’s fighters and asked for medicines from their camp. Brother Nimetz pursued a different lead and asked you to recover the Skullsplitter fetishes.', '尤瓦中士派你对付库尔森的战士，又托你从他们的营地取来药物。尼麦兹修士追查的是另一条线索，请你去收集劈颅巨魔的神像。')),
        chapter(L('The Colonel’s Compound', '上校的营地'), [202, 95384, 95385], L('You faced Kurzen and brought mystical writings to Dudd Fizzlescroll.', '你击败了库尔森，又把秘法文稿带给达德·嘶卷。'),
          L('Lieutenant Doren sent you after Kurzen himself. You defeated the colonel and his followers. The partial notes and the torn scroll gave Dudd Fizzlescroll further material to examine.', '多伦上尉派你去对付库尔森本人。你击败了上校和他的追随者。不完整的秘法笔记和撕碎的卷轴，又给了达德·嘶卷更多可供研究的材料。'))
      ],
      ending(L('The Battle and the Investigation', '战斗与调查'), L('Kurzen’s defeat ended the fight at his compound. Questions about the magic associated with his condition led onward to Loremaster Dibbs and the Drowned City.', '库尔森败亡，营地里的战斗也随之结束。但他的异状与何种魔法有关，这个疑问还要到博学者迪布斯和沉没之城那里去寻找答案。')),
      ['guide-kurzen', 'guide-drowned'], ['drowned-city'],
      [person('brother-nimetz', 1, L('Brother Nimetz', '尼麦兹修士'), L('The rebel who investigated the magical connection.', '反抗军的修士，负责调查背后的魔法。')),
        person('colonel-kurzen', 2, L('Colonel Kurzen', '库尔森上校'), L('The commander entrenched against the former members of his expedition.', '盘踞营地、与昔日远征队部下为敌的指挥官。'))]),

    cortello: story(
      L('A riddle aboard a Bloodsail ship promised something hidden far inland.', '血帆海盗船上的一道谜题，许诺在遥远的内陆藏着什么东西。'),
      [
        chapter(L('A Soggy Scroll', '浸水的卷轴'), [624, 625], L('You followed two riddles from the Bloodsail coast to Dustwallow Marsh.', '你解开两道谜题，从血帆海盗出没的海岸一路来到尘泥沼泽。'),
          L('You picked up Cortello’s riddle on a pirate ship. It led to a soggy scroll in the Swamp of Sorrows, and the next clue took you into a cave in Dustwallow.', '你在一艘海盗船上捡到科泰罗的谜题。它指向悲伤沼泽里一张浸水的卷轴，下一条线索又把你带进尘泥沼泽的一处洞穴。')),
        chapter(L('The Hinterlands Falls', '辛特兰的瀑布'), [626], L('The last riddle brought you to the waterfall where Cortello’s treasure lay.', '最后一道谜题把你带到瀑布下，科泰罗的宝藏就在那里。'),
          L('The musty scroll sent you across another stretch of the Eastern Kingdoms. At the waterfall on the Hinterlands coast, the trail ended at Cortello’s treasure.', '发霉的卷轴让你再度横跨东部王国。在辛特兰海岸的瀑布旁，线索的尽头正是科泰罗的宝藏。'))
      ],
      ending(L('The Journey Was the Clue', '旅途本身就是线索'), L('The treasure hunt ties together three later stops on the route. Each scroll gives the next place through a riddle.', '这场寻宝把旅程后段的三处地方串联起来，每张卷轴都用一道谜题指明下一站。')),
      ['guide-cortello'], ['bloodsail']),

    'sunken-temple': story(
      L('An Explorers’ League inquiry and a study of old troll stonework both led below the Pool of Tears.', '探险者协会的调查，以及对古代巨魔石刻的研究，都通向泪水之池的水下。'),
      [
        chapter(L('Finding the Temple', '寻找神庙'), [1448, 1449, 1450, 1451, 1452, 1469], L('You found the temple and took Rhapsody’s account back to Brohann.', '你找到了神庙，又把拉普索迪的讲述带给布罗哈恩。'),
          L('Brohann Caskbelly sent you to find the ruins in the Swamp of Sorrows. His inquiry then took you through the Wildhammers to Rhapsody Shindigger. After assembling Rhapsody’s drink from ingredients across Kalimdor, you heard his tale and returned with it to Stormwind.', '布罗哈恩·铁桶派你去悲伤沼泽寻找废墟，随后又让你经由蛮锤矮人找到拉普索迪·铁铲。你从卡利姆多各地凑齐了拉普索迪那杯鸡尾酒的原料，听他讲完故事，再带着故事回到暴风城。')),
        chapter(L('Tablets and Statues', '石板与雕像'), [1475, 3445, 3444, 3446, 3447], L('You recovered Atal’ai tablets and followed Marvon’s clues in the temple’s lower chambers.', '你找回了阿塔莱石板，又循着玛尔冯的线索探查神庙的底层。'),
          L('Brohann asked you to return with tablets from inside. Marvon Rivetseeker sent you back by a second route of inquiry, through the Stone Circle and the statues that guarded the altar’s secret.', '布罗哈恩请你再去一趟，从神庙里带回石板。玛尔冯·瑞文斯克则另有一条调查线索，从石环一直查到守护祭坛秘密的雕像，让你又一次走进神庙。')),
        chapter(L('The Essence of Eranikus', '伊兰尼库斯精华'), [3373], L('You placed Eranikus’s essence in the font inside the temple.', '你把伊兰尼库斯精华放入神庙中的泉池。'),
          L('After the confrontation with the Shade of Eranikus, you carried the dragon’s essence to the font. It was a trace of the green flight’s long watch over the sunken sanctuary.', '与伊兰尼库斯的阴影交战之后，你带着这头巨龙的精华来到泉池。绿龙军团曾长久守望这座沉没的圣所，精华便是那段岁月的余痕。'))
      ],
      ending(L('Guardians beneath the Water', '水下的守护者'), L('The temple drew the Atal’ai and the green dragons for different reasons. The League’s tablets and the dragon’s essence show two sides of that history.', '阿塔莱巨魔与绿龙，因不同的缘由来到这座神庙。协会的石板与巨龙的精华，呈现了这段历史的两面。')),
      ['ss-temple', 'ss-classic'], ['mosharu'],
      [person('brohann-caskbelly', 1, L('Brohann Caskbelly', '布罗哈恩·铁桶'), L('The Explorers’ League contact in Stormwind.', '探险者协会在暴风城的联络人。')),
        person('marvon-rivetseeker', 2, L('Marvon Rivetseeker', '玛尔冯·瑞文斯克'), L('The archaeologist following the Stone Circle.', '追查石环线索的考古学家。'))]),

    'uldaman-discs': story(
      L('A missing party of explorers brought the League to a sealed chamber and a much older record.', '一支探险队失踪，让协会找到了一间封闭的密室，以及一份古老得多的记录。'),
      [
        chapter(L('The Lost Dwarves', '失踪的矮人'), [2398, 2240], L('You found Baelog’s party and reached Uldaman’s hidden chamber.', '你找到了巴尔洛戈一行人，又进入了奥达曼的密室。'),
          L('Prospector Stormpike sent you to find the dwarves missing in Uldaman. Baelog pointed you deeper into the ruin toward a chamber hidden from the excavation.', '勘察员雷矛派你去寻找在奥达曼失踪的矮人。巴尔洛戈指引你继续深入，前往挖掘队尚未发现的一间密室。')),
        chapter(L('The Discs of Norgannon', '诺甘农圆盘'), [2278, 2279, 2439], L('You heard the Lore Keeper and brought a copy of the discs back to Ironforge.', '你听了看守者的讲述，把圆盘的抄本带回铁炉堡。'),
          L('Beyond the titan guardians, the Discs of Norgannon gave you access to the Lore Keeper. You took a copy of the record to High Explorer Magellas, who put the find in the hands of the League.', '越过泰坦的守卫，诺甘农圆盘让你见到了看守者。你把记录的抄本交给资深探险家麦格拉斯，这一发现就此归入协会手中。'))
      ],
      ending(L('A Record of the Makers', '造物者的记录'), L('The Lore Keeper preserves a titan account of the earthen and the changes that befell them. Uldaman gives the League evidence about its own people’s origins.', '看守者保存着泰坦对土灵及其种种变化的记述。奥达曼为协会提供了证据，让他们得以了解自己族人的起源。')),
      ['ba-lost', 'ba-discs'], ['badlands-excavation'],
      [person('prospector-stormpike', 1, L('Prospector Stormpike', '勘察员塔伯斯·雷矛'), L('The League’s contact in Ironforge.', '探险者协会在铁炉堡的联络人。')),
        person('lore-keeper-norgannon', 2, L('Lore Keeper of Norgannon', '诺甘农的看守者'), L('The keeper who spoke for the records in the discs.', '替圆盘中的记录说话的看守者。'))]),

    mosharu: story(
      L('Yeh’kinya needed the words of the dead to begin his investigation into Hakkar.', '叶基亚要调查哈卡，首先需要亡者的话语。'),
      [
        chapter(L('The Spirits and the Tablets', '灵魂与石板'), [3520, 3527], L('You helped Yeh’kinya question the screecher spirits and recovered the tablets of Mosh’aru.', '你帮叶基亚询问尖啸者的灵魂，又找回了摩沙鲁石板。'),
          L('You called forth the spirits of Feralas’s screechers on Yeh’kinya’s behalf. Their lore led to two tablets held in Zul’Farrak. What the tablets said would take you from Tanaris to the Hinterlands.', '你替叶基亚唤出菲拉斯尖啸者的灵魂。它们知晓的往事，指向藏在祖尔法拉克的两块石板。石板上的内容，又将把你从塔纳利斯引向辛特兰。')),
        chapter(L('An Egg for the Avatar', '化身之卵'), [4787, 3528], L('You brought back the ancient egg and filled it at the Temple of Atal’Hakkar.', '你带回了远古之卵，又在阿塔哈卡神庙将它充满。'),
          L('You fetched the ancient egg from Jintha’Alor. Inside the Sunken Temple, the ritual drew out Hakkar’s avatar, and you used the egg to capture its essence for Yeh’kinya.', '你从辛萨罗取来远古之卵。在沉没的神庙里，仪式引出了哈卡的化身，你用这枚卵为叶基亚收取了它的精华。'))
      ],
      ending(L('The Vessel', '容器'), L('Yeh’kinya was assembling the objects needed to call up Hakkar’s avatar. The trail from spirit to tablet to egg led directly into the worship the temple was built to conceal.', '叶基亚一直在收集召唤哈卡化身所需的物品。从灵魂到石板，再到那枚卵，这条线索直通神庙极力掩藏的信仰。')),
      ['ta-spirits', 'ta-egg', 'ss-avatar'], ['sunken-temple'],
      [person('yehkinya', 1, L('Yeh’kinya', '叶基亚'), L('The scholar who sent you after the prophecy and the egg.', '派你去寻找预言和远古之卵的学者。'))]),
    sharpbeak: story(
      L('The Wildhammer gryphon master wanted to know where the Witherbark had taken Sharpbeak.', '蛮锤矮人的狮鹫管理员想知道，枯木巨魔把沙普比克带去了哪里。'),
      [
        chapter(L('Empty Cages', '空笼子'), [2988, 2989], L('You checked the Witherbark cages and searched the Altar of Zul.', '你检查了枯木巨魔的牢笼，又搜索了祖尔祭坛。'),
          L('Gryphon Master Talonaxe sent you into the Witherbark settlements. You searched the cages and the altar, but the hunt for his missing gryphon had to go farther.', '狮鹫管理员鹰斧派你前往枯木巨魔的聚落。你搜遍了牢笼和祭坛，但要找到他失踪的狮鹫，还得走得更远。')),
        chapter(L('The Divination', '占卜'), [2990, 2991, 2992], L('You recovered Nekrum’s medallion from Zul’Farrak and took it to Thadius Grimshade.', '你从祖尔法拉克取回耐克鲁姆的徽章，把它带给萨迪斯·格希德。'),
          L('Talonaxe put you in touch with Thadius Grimshade at Nethergarde. The medallion you brought back from Zul’Farrak let him perform a divination and find where Sharpbeak was held.', '鹰斧让你去守望堡找萨迪斯·格希德。你从祖尔法拉克带回的徽章，让他得以施行占卜，看到沙普比克被关押的地方。'))
      ],
      ending(L('A Lead to Jintha’Alor', '辛萨罗的线索'), L('The vision sets up the later rescue in the Hinterlands. This part of the route follows the evidence from the cages to the gryphon’s location.', '占卜中的景象，为日后在辛特兰的营救做好了铺垫。这段旅程从空笼子开始，一路追查到狮鹫的下落。')),
      ['guide-sharpbeak'], ['mosharu'],
      [person('talonaxe', 1, L('Gryphon Master Talonaxe', '狮鹫管理员沙拉克·鹰斧'), L('The Wildhammer looking for Sharpbeak.', '寻找沙普比克的蛮锤矮人。')),
        person('thadius-grimshade', 2, L('Thadius Grimshade', '萨迪斯·格希德'), L('The diviner at Nethergarde Keep.', '守望堡的占卜师。'))]),

    feathermoon: story(
      L('Shandris Feathermoon’s patrols had a new neighbor in the ruins of Solarsal.', '珊蒂斯·羽月的巡逻队发现，索兰萨尔废墟里来了新邻居。'),
      [
        chapter(L('Signs at Solarsal', '索兰萨尔的迹象'), [2866, 2867, 3130], L('You confirmed the naga presence at Solarsal and reported it to Feathermoon.', '你证实纳迦已占据索兰萨尔，并向羽月要塞报告。'),
          L('Shandris sent you to the old ruins to see what was happening there. Your report put Latronicus Moonspear to work against the Hatecrest naga.', '珊蒂斯派你去古老的废墟查看那里的情况。你的报告，让拉托尼库斯·月矛着手对付憎世纳迦。')),
        chapter(L('Lord Shalzaru’s Relic', '沙尔扎鲁的遗物'), [2869, 2870, 2871], L('You fought through the Hatecrest and delivered their lord’s relic to Vestia.', '你击退憎世纳迦，把他们首领的遗物交给维斯提亚。'),
          L('You brought Latronicus evidence of the naga force, then confronted Lord Shalzaru and took the relic he guarded. Vestia Moonspear received it back at Feathermoon Stronghold.', '你为拉托尼库斯带回纳迦兵力的证据，随后与沙尔扎鲁交手，夺走了他守护的遗物。维斯提亚·月矛在羽月要塞接过了它。'))
      ],
      ending(L('An Old Ruin on the Frontier', '边疆的古老废墟'), L('The naga occupation made Solarsal a current military threat for the Sentinels. Recovering the relic gave Vestia something she could study after the fighting.', '纳迦占据索兰萨尔，成了哨兵眼前的军事威胁。找回遗物之后，维斯提亚也有了战斗过后可以研究的东西。')),
      ['fe-naga'], ['missing-courier'],
      [person('shandris-feathermoon', 1, L('Shandris Feathermoon', '珊蒂斯·羽月'), L('The Sentinel commander at Feathermoon Stronghold.', '羽月要塞的哨兵指挥官。')),
        person('latronicus-moonspear', 1, L('Latronicus Moonspear', '拉托尼库斯·月矛'), L('The officer who sent you against the Hatecrest.', '派你对付憎世纳迦的军官。'))]),

    'missing-courier': story(
      L('A wrecked boat was the first clue in the disappearance of a Feathermoon courier.', '一名羽月要塞的信使失踪了，第一条线索是一艘破损的小船。'),
      [
        chapter(L('The Wreck', '残骸'), [4124, 4125, 4127, 4129, 4130], L('You found the wrecked boat and had its knife examined.', '你找到了破损的小船，又请人查验了船上的小刀。'),
          L('Latronicus put you in touch with Ginro Hearthkindle, who pointed you toward the missing courier’s route. You found the wreck and brought back a knife that Quintis Jonespyre could read for clues. It led you toward the Woodpaw gnolls.', '拉托尼库斯让你去找基恩诺·火花，他指出了失踪信使走过的路线。你找到了船只的残骸，带回一把小刀，由奎恩提斯从中读取线索。小刀把你引向木爪豺狼人。')),
        chapter(L('The Writhing Deep', '痛苦深渊'), [4131, 4135, 4281, 4265], L('The gnolls’ packs led you to the hive, where you found Raschal alive.', '豺狼人的背包把你引向虫巢，你在那里找到了活着的拉斯卡尔。'),
          L('The Woodpaw’s belongings took you toward the Writhing Deep. You recovered a parcel meant for Thalanaar and found Raschal inside a silithid pod, then got him back to the stronghold.', '木爪豺狼人的物品把你引向痛苦深渊。你找回了一件本该送往萨兰纳尔的包裹，又在异种虫的虫茧里发现了拉斯卡尔，随后护送他脱险。')),
        chapter(L('A Warning for Darnassus', '送往达纳苏斯的警告'), [4266, 4267], L('You reported the rescue to Shandris and carried a warning to Darnassus.', '你向珊蒂斯报告了营救经过，又把警告带到达纳苏斯。'),
          L('Shandris received word of the rescue and sent you to Gracina Spiritmight. By then, the mystery of one missing courier had shown how far the silithid had spread.', '珊蒂斯听说拉斯卡尔获救，便派你去找格拉希娜·灵风。至此，一名信使失踪的谜案，已让人看清异种虫扩散到了何种地步。'))
      ],
      ending(L('Beyond the Woods', '森林之外'), L('The hive was part of a threat showing up elsewhere in Kalimdor. Gracina also hears from the Gadgetzan surveyors following a separate silithid trail.', '这座虫巢只是冰山一角，同样的威胁也在卡利姆多其他地方浮现。加基森的勘探员正追查另一条异种虫的线索，他们的报告也送到了格拉希娜手中。')),
      ['guide-courier'], ['feathermoon', 'silithid-investigation'],
      [person('latronicus-moonspear', 1, L('Latronicus Moonspear', '拉托尼库斯·月矛'), L('The officer who set the search in motion.', '下令展开搜寻的军官。')),
        person('ginro-hearthkindle', 1, L('Ginro Hearthkindle', '基恩诺·火花'), L('The Feathermoon contact who pieced together the evidence.', '羽月要塞的联络人，把各项证据拼到了一起。')),
        person('gracina-spiritmight', 3, L('Gracina Spiritmight', '格拉希娜·灵风'), L('The Darnassus contact gathering reports on the silithid.', '达纳苏斯的联络人，负责汇集有关异种虫的报告。'))]),

    'silithid-investigation': story(
      L('A water survey around Gadgetzan turned into an investigation of hives spreading across southern Kalimdor.', '加基森周边的一次水源勘测，变成了对卡利姆多南部虫巢蔓延的调查。'),
      [
        chapter(L('Scrimshank’s Gear', '谢申克的设备'), [992, 82, 10, 110, 113, 162], L('You found Scrimshank’s gear and took word of the silithid to Darnassus.', '你找到谢申克的设备，又把异种虫的消息带到达纳苏斯。'),
          L('Fizzledowser’s water survey took you from the wells to the Noxious Lair. You recovered Scrimshank’s abandoned gear and brought insects to Pestlezugg for analysis. Fizzledowser then sent you to Gracina in Darnassus.', '菲兹杜瑟的水源勘测，把你从水井带到了腐化之巢。你找回谢申克遗弃的设备，又把昆虫肢体带给匹斯特苏格分析。菲兹杜瑟随后让你去达纳苏斯找格拉希娜。')),
        chapter(L('The Gorishi Hive', '格里什虫巢'), [4493, 4496, 4507], L('You followed the Gorishi trail and took the queen’s brain back to Gadgetzan.', '你追查格里什异种虫，把皇后的大脑带回加基森。'),
          L('Gracina sent you back to Pestlezugg. That led to the Gorishi in Un’Goro, where you took samples from the hive and eventually brought back the queen’s brain.', '格拉希娜让你回去找匹斯特苏格，线索由此指向安戈洛的格里什异种虫。你从虫巢采集样本，最后带回了皇后的大脑。')),
        chapter(L('Calm Before the Storm', '风暴前的平静'), [4508, 4510], L('You took the investigation’s findings back to Darnassus.', '你把调查结果带回达纳苏斯。'),
          L('Pestlezugg sent your findings to Gracina, who directed you to Idriana. The reports from remote hives had become a matter for the capital.', '匹斯特苏格把你的发现送给格拉希娜，她又让你去找伊迪瑞娜。来自偏远虫巢的报告，如今已成了都城也要过问的事。'))
      ],
      ending(L('Separate Hives, Shared Evidence', '分散的虫巢，相同的证据'), L('The survey crossed paths with reports from Feralas and Un’Goro. In Silithus, the Cenarion Circle was facing the hives directly.', '这次勘测，与来自菲拉斯和安戈洛的报告汇合到了一起。而在希利苏斯，塞纳里奥议会正直接面对这些虫巢。')),
      ['guide-silithid', 'si-hives'], ['missing-courier', 'southwind', 'twilight-lexicon'],
      [person('alchemist-pestlezugg', 1, L('Alchemist Pestlezugg', '炼金师匹斯特苏格'), L('The Gadgetzan alchemist studying the specimens.', '研究这些标本的加基森炼金师。')),
        person('gracina-spiritmight', 1, L('Gracina Spiritmight', '格拉希娜·灵风'), L('The Darnassus contact gathering reports on the silithid.', '达纳苏斯的联络人，负责汇集有关异种虫的报告。'))]),

    noggenfogger: story(
      L('Marin Noggenfogger tried to turn a cure for desert thirst into a recipe worth keeping.', '马林·诺格弗格想找到解渴的办法，却调出了一份值得留下的配方。'),
      [
        chapter(L('The Dew Gland', '露水腺'), [2605, 2606], L('You brought Marin a dew gland and took his experiment to Sprinkle.', '你给马林带来露水腺，又把他的试验品送到斯普琳科那里。'),
          L('You brought Marin Noggenfogger a dew gland from the thistleshrubs. He sent you on to Sprinkle to get help with how it tasted.', '你从灌木兽身上为马林·诺格弗格取来露水腺。他嫌味道不好，让你去找斯普琳科帮忙调味。')),
        chapter(L('Sprinkle’s Ingredient', '斯普琳科的佐料'), [2641, 2661, 2662], L('Sprinkle’s violet tragan completed the recipe for Noggenfogger Elixir.', '斯普琳科的紫色水生菇，补全了诺格弗格药剂的配方。'),
          L('Sprinkle’s recipe needed violet tragan from the Hinterlands. When you came back with it, the result went to Marin, who had an elixir ready for you to try.', '斯普琳科的配方需要辛特兰的紫色水生菇。你带回之后，成品交到了马林手里，他调好一瓶药剂，等着让你试喝。'))
      ],
      ending(L('An Accident Worth Bottling', '歪打正着的佳酿'), L('The finished elixir became a Gadgetzan specialty, with effects far beyond anything Marin needed to relieve his thirst.', '这种药剂后来成了加基森的特产，效果远远超出马林解渴的初衷。')),
      ['guide-noggenfogger'], [],
      [person('marin-noggenfogger', 1, L('Marin Noggenfogger', '马林·诺格弗格'), L('The goblin testing the dew gland recipe.', '试验露水腺配方的地精。')),
        person('sprinkle', 1, L('Sprinkle', '斯普琳科'), L('The Gadgetzan resident who supplied the missing ingredient.', '加基森的居民，提供了缺少的佐料。'))]),

    oox: story(
      L('Distress beacons from three different zones all traced back to the same inventor.', '三个不同区域传来的求救信号，都指向同一位发明家。'),
      [
        chapter(L('Three Beacons', '三个信标'), [351, 485, 2766], L('You traced distress beacons to Oglethorpe’s missing homing robots.', '你追查求救信标，找到了奥格索普失踪的导航机器人。'),
          L('You found homing signals in Tanaris, the Hinterlands and Feralas. Each beacon led to a stranded model of the same robotic chicken.', '你在塔纳利斯、辛特兰和菲拉斯分别找到了求救信标。每个信标，都通向一只被困的同型号机械小鸡。')),
        chapter(L('Three Escorts', '三次护送'), [648, 836, 2767, 3721], L('You got the robots out and went back to their inventor in Booty Bay.', '你把机器人救了出来，回到藏宝海湾去见它们的发明者。'),
          L('You kept each robot moving until it reached the coast or the port. In Booty Bay, Oglethorpe Obnoticus recognized the service you had done his inventions and gave you a mechanical chicken of your own.', '你一路护着每个机器人，直到它们抵达海岸或港口。在藏宝海湾，奥格索普·奥布诺提斯感谢你救回他的发明，送给你一只属于自己的机械小鸡。'))
      ],
      ending(L('The Inventor’s Collection', '发明家的收藏'), L('Each rescue was a local escort. Oglethorpe’s reward brought all three back together at the end.', '每次营救都只是当地的一趟护送。到了最后，奥格索普的谢礼把三段经历连在了一起。')),
      ['guide-oox'], [],
      [person('oglethorpe-obnoticus', 2, L('Oglethorpe Obnoticus', '奥格索普·奥布诺提斯'), L('The inventor who built the three homing robots.', '制造这三个导航机器人的发明家。'))]),

    'torch-retribution': story(
      L('A stranger above the Cauldron asked you to power a torch and turn it against the Dark Irons.', '大熔炉上方的一个陌生人，请你为火炬注入力量，用它对付黑铁矮人。'),
      [
        chapter(L('Forging the Torch', '锻造火炬'), [3441, 3442, 3443, 3452, 3453, 3454], L('You collected the materials Kalaran needed to make the Torch of Retribution.', '你为卡拉然收集了锻造惩戒火炬所需的材料。'),
          L('Kalaran Windblade sent you for elemental fire, golem oil, Dark Iron daggers and symbols of Ragnaros. You saw the pieces come together in the torch.', '卡拉然·温布雷派你收集元素之火、傀儡之油、黑铁矮人的匕首和拉格纳罗斯符记。你看着这些材料合为一把火炬。')),
        chapter(L('The Sentry Fires', '哨岗之火'), [3462, 3463, 3481], L('You lit the sentry braziers for Maltrake and saw who Kalaran served.', '你替玛特拉克点燃了哨塔的火盆，也看清了卡拉然为谁效力。'),
          L('Maltrake sent you to light the towers. When you returned, Kalaran revealed himself as a black dragon and left you a share of the hoard. His help against the Dark Irons had served the black dragonflight.', '玛特拉克派你去点燃哨塔。你回来时，卡拉然露出黑龙的真身，把财宝分给你一份。他协助你对付黑铁矮人，其实是为黑龙军团办事。')),
        chapter(L('A Taste of Flame', '烈焰精华'), [4022, 4024], L('The proof from Kalaran’s hoard helped you deal with Cyrus Therepentous.', '卡拉然财宝中的证物，帮你取得了塞勒斯·萨雷芬图斯的信任。'),
          L('You followed the black dragon connection to Cyrus in the Burning Steppes. His work sent you farther into Blackrock Depths, after Bael’Gar.', '你循着黑龙的线索，来到燃烧平原找到塞勒斯。他的委托让你深入黑石深渊，去对付贝尔加。'))
      ],
      ending(L('A Dragon’s Reasons', '巨龙的盘算'), L('Kalaran’s campaign made the Dark Irons a common enemy for a time. The reveal and the next meeting with Cyrus show whose interests the torch had served.', '有一阵子，卡拉然与你有着共同的敌人，那就是黑铁矮人。等他现出真身，你又见到塞勒斯，才看清火炬究竟成全了谁的利益。')),
      ['sg-flame', 'guide-torch', 'guide-taste'], ['onyxia-alliance'],
      [person('kalaran-windblade', 1, L('Kalaran Windblade', '卡拉然·温布雷'), L('The stranger who commissioned the torch.', '委托你打造火炬的陌生人。')),
        person('squire-maltrake', 2, L('Squire Maltrake', '侍卫玛特拉克'), L('The man who sent you to light the sentry fires.', '派你去点燃哨岗火盆的人。'))]),

    'rakh-likh': story(
      L('A dead soldier had been waiting near the road through the Blasted Lands to tell his story.', '诅咒之地的道路旁，一名死去的士兵一直等着有人听他讲述往事。'),
      [
        chapter(L('The Fallen Hero', '阵亡的英雄'), [2783, 2801], L('You heard the fallen hero’s account of his command and the demon behind its fate.', '阵亡的英雄讲述了自己的部队，以及造成他们命运的恶魔。'),
          L('Ambassador Ardalan sent you to the Fallen Hero of the Horde. The ghost told you about the soldiers he had led and the bargains that had drawn them into the service of a demon.', '奥达兰大使让你去见部落英雄的灵魂。亡魂说起他带领过的士兵，以及一桩桩使他们沦为恶魔仆从的交易。')),
        chapter(L('The Binding Stones', '禁锢之石'), [2681, 2702, 2701, 3628], L('You broke the servants’ bindings, sought the old heroes’ aid and faced Rakh’likh.', '你打破仆从身上的禁锢，寻求古代英雄的帮助，最后直面拉瑟莱克。'),
          L('You dealt with the stones that held the demon’s servants, sought Corporal Splithoof and followed the trail to the confrontation with Rakh’likh. You brought the Fallen Hero the Defiler’s severed horn.', '你处理了禁锢恶魔仆从的石头，找到桑德·裂蹄，又循着线索来到与拉瑟莱克决战的地方。你把污染者被斩断的角带给了阵亡的英雄。'))
      ],
      ending(L('What the Ghost Needed', '亡魂的心愿'), L('The guide first brings you to hear the ghost’s account. The longer quest line lets you act on it and confront the demon responsible.', '旅程先让你听到亡魂的讲述。更长的任务线，则让你有机会付诸行动，与造成这一切的恶魔对决。')),
      ['bl-grace', 'bl-stones', 'bl-demon'], [],
      [person('fallen-hero', 1, L('Fallen Hero of the Horde', '部落英雄的灵魂'), L('The dead commander who sought help against Rakh’likh.', '阵亡的指挥官，寻求帮助以对抗拉瑟莱克。'))]),

    'scourge-cauldrons': story(
      L('At Chillwind Camp, the Alliance traced the Scourge’s plague to cauldrons set in the old farms.', '联盟在冰风岗查明，天灾军团的瘟疫来自旧日农场里的一口口大锅。'),
      [
        chapter(L('Felstone Field', '费尔斯通农场'), [5092, 5215, 5216, 5217], L('You cleared a path and brought the first cauldron sample back to Chillwind Camp.', '你清出一条路，把第一口瘟疫之锅的样本带回冰风岗。'),
          L('Commander Valorfist sent you to High Priestess MacDonnell once you had cleared undead from the road. You took the key from the Felstone cauldron lord and returned to camp with what MacDonnell needed.', '你清除了路上的亡灵，指挥官瓦罗菲斯特便让你去见高阶牧师玛多妮尔。你从费尔斯通的护锅者身上取得钥匙，带着玛多妮尔所需的东西返回营地。')),
        chapter(L('The Other Farms', '其余的农场'), [5219, 5220, 5222, 5223, 5225, 5226, 5237], L('You investigated the other three cauldrons and reported back to Valorfist.', '你调查了另外三口瘟疫之锅，再向瓦罗菲斯特复命。'),
          L('You repeated the work at Dalson’s Tears, the Writhing Haunt and Gahrron’s Withering. After the last return to MacDonnell, Valorfist could close the operation.', '你在达尔松之泪、嚎哭鬼屋和盖罗恩农场重复了同样的工作。最后一次向玛多妮尔复命之后，瓦罗菲斯特便可以结束这次行动了。'))
      ],
      ending(L('The Machinery of the Plague', '瘟疫的机器'), L('The Scourge made the farms that once fed the region part of its plague operation. The families still at those farms have stories of their own.', '天灾军团把曾经养活这片土地的农场，变成了散播瘟疫的一环。仍留在农场里的人家，也各有自己的故事。')),
      ['wp-cauldrons', 'wp-felstone'], ['janice-felstone', 'darrowshire'],
      [person('ashlam-valorfist', 1, L('Commander Ashlam Valorfist', '指挥官阿什拉姆·瓦罗菲斯特'), L('The commander at Chillwind Camp.', '冰风岗的指挥官。')),
        person('macdonnell', 1, L('High Priestess MacDonnell', '高阶牧师玛多妮尔'), L('The priestess investigating the Scourge cauldrons.', '调查瘟疫之锅的牧师。'))]),

    'janice-felstone': story(
      L('A parcel from one of the plagued farms was still waiting to reach Stormwind.', '一座染上瘟疫的农场里，还有一件包裹等着送往暴风城。'),
      [
        chapter(L('Janice’s Parcel', '詹妮丝的包裹'), [5021, 5022, 5048], L('You carried Janice’s parcel to Stormwind and found Ol’ Emma.', '你把詹妮丝的包裹带到暴风城，找到了艾玛。'),
          L('Janice’s errand took you from Felstone Field to Royal Factor Bathrilor in Stormwind. He sent you to Ol’ Emma, who remembered Janice and gave you something to carry back.', '詹妮丝的托付，让你从费尔斯通农场一路来到暴风城，见到了皇家代理人巴瑟罗尔。他指引你去找艾玛。艾玛还记得詹妮丝，又给了你一件东西带回去。')),
        chapter(L('Two Halves', '两半护符'), [5050, 5051], L('You reunited the two halves of Janice’s good luck charm.', '你让詹妮丝好运护符的两半重新合在一起。'),
          L('You brought the charm back to Janice and recovered its other half from the farm. Bringing the pieces together gave her the closure the undelivered parcel had held up.', '你把护符带给詹妮丝，又从农场里找回另一半。两半合一，那件迟迟未能送出的包裹所耽搁的心愿，也终于了结。'))
      ],
      ending(L('A Family at Felstone', '费尔斯通一家'), L('Janice’s story gives the ruined farm a family history alongside the military work at its cauldron.', '瘟疫之锅旁有战事，也有詹妮丝的故事。这座荒废的农场，因此多了一段家族往事。')),
      ['guide-janice'], ['scourge-cauldrons'],
      [person('janice-felstone', 1, L('Janice Felstone', '詹妮丝·费尔斯通'), L('The spirit waiting at her family’s farm.', '在自家农场徘徊等待的亡魂。')),
        person('ol-emma', 1, L('Ol’ Emma', '艾玛'), L('The person in Stormwind who knew Janice’s family.', '暴风城里认识詹妮丝一家的人。'))]),

    jaedenar: story(
      L('The Emerald Circle sent you after the fel power in Shadow Hold. Inside, you found someone who needed to get out.', '翡翠议会派你去对付暗影堡中的邪能。你在里面发现，还有人等着逃出来。'),
      [
        chapter(L('Water from a Corrupted Well', '腐化之井的水'), [5155, 5157, 5158, 5159], L('You took Jaedenar’s moonwell water to a shaman who could cleanse it.', '你取来加德纳尔的月亮井水，交给一位能够净化它的萨满。'),
          L('Greta Mosshoof asked you to investigate the cult and bring back moonwell water. You took it to Islen Waterseer, who prepared it for the next descent into Jaedenar.', '格雷塔·苔蹄请你调查教派，并带回月亮井水。你把水交给水之先知伊斯伦，她为你重返加德纳尔做好了准备。')),
        chapter(L('The Flames of Protection', '护卫之焰'), [5165, 5242, 5156], L('You doused the braziers and went after Shadow Lord Fel’dan.', '你熄灭了火盆，又去讨伐暗影领主费尔丹。'),
          L('You used the cleansed water to put out four braziers in Shadow Hold, then confronted Fel’dan and his allies. Outside the stronghold, Taronn Redfeather was checking the damage around Shatter Scar Vale.', '你用净化过的水熄灭了暗影堡的四座火盆，随后与费尔丹及其同伙对决。在堡外，塔诺恩·红羽正在查看碎痕谷一带的损害。')),
        chapter(L('The Red Key', '红钥匙'), [5202, 5203, 5204, 5385], L('You freed Arko’narin and brought back word of Trey Lightforge’s fate.', '你救出了亚科纳琳，又带回了特雷·莱弗治遇难的消息。'),
          L('A red key led to Arko’narin’s cage. You protected her as she fought her way out, then returned for Trey Lightforge. After facing Rakaiah, you found Trey’s remains and took the news to Jessir Moonbow.', '一把红钥匙通向亚科纳琳的囚笼。你护着她杀出重围，随后又回去寻找特雷·莱弗治。与拉凯雅交战之后，你找到了特雷的遗骸，把消息带给杰希尔·月弓。'))
      ],
      ending(L('What Shadow Hold Took', '暗影堡夺走了什么'), L('Breaking the cult’s protection and rescuing Arko’narin dealt with the same stronghold from different directions. Her story shows what its prisoners had endured.', '破除教派的防护，救出亚科纳琳，是从两个方向对付同一座堡垒。她的经历，也让人知道囚徒们承受过什么。')),
      ['guide-jaedenar', 'guide-arkonarin', 'fw-classic'], ['winterfall'],
      [person('greta-mosshoof', 1, L('Greta Mosshoof', '格雷塔·苔蹄'), L('The Emerald Circle druid investigating Jaedenar.', '调查加德纳尔的翡翠议会德鲁伊。')),
        person('arkonarin', 3, L('Arko’narin', '亚科纳琳'), L('The captive who fought her way out of Shadow Hold.', '杀出暗影堡的囚徒。'))]),

    maraudon: story(
      L('Maraudon held both the remains of a broken family and the means to remember it.', '玛拉顿里，留着一个破碎家庭的遗存，也留着让人记起它的办法。'),
      [
        chapter(L('The Pariah and the Scepter', '贱民与节杖'), [7067, 7044, 7046], L('You recovered the centaur khans’ relics and helped Celebras restore his scepter.', '你找回了半人马可汗的遗物，又帮塞雷布拉斯修复了节杖。'),
          L('The Centaur Pariah sent you after the pieces of the Amulet of Union. Inside Maraudon, Cavindra told you about Celebras, whose own scepter had been broken. You carried its pieces to him and helped him put it back together.', '半人马贱民让你去收集联合坠饰的碎片。在玛拉顿，凯雯德拉说起了塞雷布拉斯，他自己的节杖已经折断。你把碎片带给他，帮他将节杖重新拼合。')),
        chapter(L('A Seed for Moonglade', '送往月光林地的种子'), [7065, 7066], L('After Theradras fell, you took Zaetar’s seed to Keeper Remulos.', '瑟莱德丝倒下后，你把扎尔塔的种子交给守护者雷姆洛斯。'),
          L('You faced Princess Theradras at the heart of the caverns. Zaetar’s spirit appeared afterward and entrusted you with a seed. You carried it to his brother Remulos in Moonglade.', '你在洞穴深处与瑟莱德丝公主交战。战后，扎尔塔的灵魂现身，把一枚种子托付给你。你将它带到月光林地，交给他的兄弟雷姆洛斯。'))
      ],
      ending(L('Zaetar’s Family', '扎尔塔的家人'), L('The centaur khans and Zaetar’s spirit tell different parts of Maraudon’s family history. The seed carried that history out of the caverns and back to Zaetar’s kin.', '半人马可汗与扎尔塔的灵魂，各自讲述了玛拉顿家族往事的一部分。种子把这段往事带出洞穴，送回了扎尔塔的亲人身边。')),
      ['de-scepter', 'de-seed'], [],
      [person('celebras', 1, L('Celebras', '赎罪的塞雷布拉斯'), L('The keeper who restored the scepter.', '修复节杖的守护者。')),
        person('zaetar', 2, L('Zaetar', '扎尔塔'), L('The spirit who entrusted you with the seed.', '将种子托付给你的灵魂。'))]),

    equinex: story(
      L('A search through Darnassus’s archives gave Troyas a way to recover a relic in Feralas.', '在达纳苏斯的档案中，特洛亚斯找到了取回菲拉斯一件圣物的办法。'),
      [
        chapter(L('A Borrowed History', '借出的史书'), [2939, 2940, 2941, 2944, 2943], L('You recovered the Feralas history and brought Daryn’s findings back to Troyas.', '你找回了菲拉斯的历史，又把达蕾恩的发现带给特洛亚斯。'),
          L('Troyas Moonbreeze sent you to Daryn Lightwind for a copy of the history. Tracking down the borrowed material sent you first to Curgle and then to photograph Gammerita. You brought what Daryn learned back to Feralas.', '特洛亚斯·月风派你去找达蕾恩·轻风，借阅一本史书。为了找回这份借出的资料，你先去见克格尔，又给加莫里塔拍了照片。最后，你把达蕾恩查到的内容带回菲拉斯。')),
        chapter(L('The Equinex Monolith', '艾奎尼克斯石碑'), [2879, 2942], L('You charged the stave and recovered the Morrow Stone.', '你为法杖注入能量，取得了晨光石。'),
          L('Troyas sent you to the Ruins of Ravenwind. You brought the charged Stave of Equinex to the monolith, which gave up the Morrow Stone.', '特洛亚斯派你前往鸦风废墟。你带着注满能量的艾奎尼克斯法杖来到石碑前，石碑便交出了晨光石。'))
      ],
      ending(L('The Archives and the Ruins', '档案与废墟'), L('The archive supplied the clues that made the old night elf monument intelligible. Troyas could study the stone after you brought it out.', '档案提供的线索，让这座暗夜精灵的古碑不再难解。你取出石头之后，特洛亚斯便可以着手研究了。')),
      ['guide-equinex'], ['feathermoon'],
      [person('troyas-moonbreeze', 1, L('Troyas Moonbreeze', '特洛亚斯·月风'), L('The scholar looking for the Morrow Stone.', '寻找晨光石的学者。')),
        person('daryn-lightwind', 1, L('Daryn Lightwind', '达蕾恩·轻风'), L('The librarian who helped reconstruct the history.', '帮忙还原这段历史的图书管理员。'))]),

    'arcane-runes': story(
      L('Tymor needed someone to take rubbings from the Highborne ruins on Azshara’s coast.', '泰摩尔需要有人从艾萨拉海岸的上层精灵废墟拓回符文。'),
      [
        chapter(L('Four Runes', '四块符文'), [3448, 3449], L('You took four rune rubbings from the ruins of Eldarath.', '你从埃达拉斯废墟拓下了四块符文。'),
          L('Historian Karnik handed the investigation over to Tymor. He sent you to the Ruins of Eldarath, where you took rubbings from four named runes.', '史学家卡尼克把调查交给泰摩尔。他派你前往埃达拉斯废墟，从四块各有名称的符文上制作拓片。')),
        chapter(L('The Signal', '信号'), [3450, 3461, 3451], L('Xiggs Fuselighter helped you send the rubbings back to Ironforge.', '希格斯·熔火帮你把拓片送回铁炉堡。'),
          L('The collection depended on a pilot. You worked with Xiggs Fuselighter and his signal so the rubbings could reach Tymor in Ironforge.', '要把拓片取走，还得靠一位飞行员。你配合希格斯·熔火和他的信号，让拓片送到了铁炉堡的泰摩尔手中。'))
      ],
      ending(L('A Record That Could Travel', '可以带走的记录'), L('The rubbings gave Tymor a record of the runes without removing the stones from Eldarath.', '有了拓片，泰摩尔不必把石头从埃达拉斯搬走，也能得到符文的记录。')),
      ['guide-arcane-runes'], [],
      [person('tymor', 1, L('Tymor', '泰摩尔'), L('The Ironforge scholar who commissioned the rubbings.', '委托制作拓片的铁炉堡学者。')),
        person('xiggs-fuselighter', 2, L('Xiggs Fuselighter', '希格斯·熔火'), L('The pilot who handled the pickup.', '负责接送拓片的飞行员。'))]),
    'alcaz-prison': story(
      L('A report that Varian had washed ashore sent SI:7 from Stormwind to Theramore and on to a secret prison.', '有报告说瓦里安被冲上了岸。军情七处为此从暴风城查到塞拉摩，又一路追查到一座秘密监狱。'),
      [
        chapter(L('Our Man in Theramore', '塞拉摩的内线'), [95194, 95196, 95198], L('You found Sully McCleary and took a guard’s place to learn what Theramore knew.', '你找到萨利·麦克利里，又顶替了一名卫兵，打听塞拉摩究竟知道些什么。'),
          L('Mathias Shaw sent you to Theramore, where Sully McCleary was following the story of a castaway who said he was Varian. You went to the tower and stood in for one of Jaina’s guards to learn what had happened to the man.', '马迪亚斯·肖尔派你前往塞拉摩。萨利·麦克利里正在那里追查一名自称瓦里安的落难者。你来到高塔，顶替吉安娜的一名卫兵，打探那人的下落。')),
        chapter(L('Into Alcaz', '潜入奥卡兹'), [95262, 96381, 95263, 95264], L('You searched Alcaz Prison and carried a report of the king’s death back to SI:7.', '你搜查了奥卡兹监狱，把一份国王死讯的报告带回军情七处。'),
          L('Sully sent you to the prison on Alcaz Island, where the naga had attacked. You found a report saying the king had been killed in an escape attempt. You took it to Sully, then carried the news to Shaw.', '萨利派你前往奥卡兹岛上的监狱，纳迦刚刚袭击过那里。你找到一份报告，上面说国王在越狱时遇害。你先把报告交给萨利，随后又将消息带给肖尔。')),
        chapter(L('The Other Prisoner', '另一名囚徒'), [96335, 96337], L('You helped the prisoner in iron chains and followed his directions to a trunk.', '你帮助了铁链囚徒，又按他的指点找到了一口箱子。'),
          L('You found another prisoner in Alcaz and recovered the key to his shackles. Mason Connery sent you after a trunk with something he valued more than its contents might suggest.', '你在奥卡兹发现另一名囚徒，又找到了他镣铐的钥匙。梅森·康纳利让你去找一口箱子，里面的东西看似寻常，他却格外珍视。'))
      ],
      ending(L('What SI:7 Could Report', '军情七处能上报的事'), L('The prison report is what your investigation turned up at Alcaz. The quest leaves Varian’s wider story unresolved, much as the earlier inquiry stopped after Hendel’s arrest.', '监狱里的报告，就是你在奥卡兹查到的全部。任务没有交代瓦里安后来的命运，正如先前的调查，也在亨德尔被捕后戛然而止。')),
      ['guide-alcaz', 'guide-somber', 'guide-iron-chains'], ['missing-diplomat', 'onyxia-alliance'],
      [person('mathias-shaw', 1, L('Mathias Shaw', '马迪亚斯·肖尔'), L('The head of SI:7, who sent you to Theramore.', '军情七处的首领，派你前往塞拉摩。')),
        person('sully-mccleary', 1, L('Sully McCleary', '萨利·麦克利里'), L('The SI:7 agent in Theramore.', '军情七处在塞拉摩的特工。')),
        person('mason-connery', 3, L('Mason Connery', '梅森·康纳利'), L('The other prisoner you helped free.', '你协助脱困的另一名囚徒。'))]),

    'ungoro-pylons': story(
      L('J.D. Collie wanted to know whether Un’Goro’s loose crystals and its great pylons were part of the same system.', '科琳想知道，安戈洛散落的水晶与高大的水晶塔，是否同属一套装置。'),
      [
        chapter(L('Four Colors', '四种颜色'), [4284], L('You brought Collie a set of Un’Goro’s power crystals.', '你给科琳带来了一套安戈洛的能量水晶。'),
          L('At Marshal’s Refuge, Collie asked you to bring crystals of four colors. They gave her a starting point for studying the standing pylons.', '在马绍尔营地，科琳请你带来四种颜色的水晶，好以此为起点研究矗立的水晶塔。')),
        chapter(L('North, East and West', '北、东、西'), [4285, 4287, 4288, 4321], L('You examined three pylons and brought the observations back to Collie.', '你查看了三座水晶塔，把观察结果带给科琳。'),
          L('You visited the northern, eastern and western pylons and saw how the crystals responded. Collie drew the findings together and showed you how to use the structures.', '你走访了北部、东部和西部的水晶塔，观察水晶有何反应。科琳把这些发现归纳起来，又教你如何使用这些装置。'))
      ],
      ending(L('A Working Discovery', '派得上用场的发现'), L('The trip turned scattered crystals into something you could use at all three pylons. It also left an open question about the people who first set them up.', '这趟旅程，让散落的水晶变成了能在三座塔上使用的东西。至于最初建造它们的是谁，仍是一个未解的问题。')),
      ['ug-crystals', 'ug-pylon'], ['linken'],
      [person('jd-collie', 1, L('J.D. Collie', '科琳'), L('The gnome at Marshal’s Refuge who studied the pylons.', '马绍尔营地里研究水晶塔的侏儒。'))]),

    linken: story(
      L('A wrecked raft and a small pack led you to a traveler who could barely remember his own adventure.', '一只破碎的木筏和一个小背包，把你引向一名几乎想不起自己冒险经历的旅人。'),
      [
        chapter(L('The Pack and the Potion', '背包与药剂'), [3844, 3845, 3908, 3909], L('You traced the pack to Linken and sought Donova’s help with his memory.', '你循着背包找到林克，又请多诺瓦帮他恢复记忆。'),
          L('You found a compass, a map and a key in the pack and took them to Linken. His memory sent you to Donova Snowden in Winterspring, whose Videre Elixir opened an unusual line of inquiry.', '你在背包里找到指南针、地图和钥匙，把它们带给林克。他的记忆让你前往冬泉谷去见多诺瓦·雪山。她的视灵药剂，开启了一条不寻常的调查线索。')),
        chapter(L('The Grave and the Sword', '坟墓与长剑'), [3912, 3913, 3914, 3941, 3942], L('A conversation with the dead led to Linken’s sword and more help from Collie.', '与亡者的一番交谈，引出了林克的剑，也让科琳再次伸出援手。'),
          L('The elixir let you speak to Gaeriyan at the graveyard. What you learned there led to Linken’s sword. Back in Un’Goro, J.D. Collie and then Eridan Bluewind helped work through what Linken could remember.', '药剂让你得以在墓地与加里杨交谈。你在那里打听到的事，通向了林克的剑。回到安戈洛后，科琳和艾瑞丹·蓝风先后帮忙梳理林克能想起的往事。')),
        chapter(L('The Golden Flame', '金色火焰'), [4084, 4005, 3961, 3962], L('You brought Linken the means to face Blazerunner and recovered the Golden Flame.', '你为林克带来对付火焰使者的办法，又取得了金色火焰。'),
          L('You worked with Eridan to make the silver heart and obtain the totem of Aquementas. With the pieces in place, Linken sent you to face Blazerunner on Fire Plume Ridge.', '你与艾瑞丹一起制作银爪铁心，又取得了亚奎门塔斯的图腾。一切就绪之后，林克派你前往火羽山，迎战火焰使者。'))
      ],
      ending(L('A Traveler’s Lost Story', '旅人遗失的故事'), L('The objects in the pack turned out to be the start of a story Linken needed help to reconstruct. The Golden Flame was the adventure he had been looking for.', '背包里的物品，原来是一段往事的开头，林克需要别人帮忙才能把它拼凑起来。而金色火焰，正是他一直追寻的冒险。')),
      ['guide-linken', 'guide-blazerunner'], ['ungoro-pylons', 'winterfall'],
      [person('linken', 1, L('Linken', '林克'), L('The traveler who had lost his memory.', '失去记忆的旅人。')),
        person('donova-snowden', 1, L('Donova Snowden', '多诺瓦·雪山'), L('The traveler in Winterspring who knew about the elixir.', '住在冬泉谷、知道药剂来历的旅人。')),
        person('jd-collie', 2, L('J.D. Collie', '科琳'), L('The gnome who helped Linken remember.', '帮林克找回记忆的侏儒。'))]),

    winterfall: story(
      L('A flask of firewater gave Donova Snowden a lead on the Winterfall’s violence.', '一瓶火酒，让多诺瓦·雪山找到了冬泉熊怪为何行凶的线索。'),
      [
        chapter(L('From Firewater to Felwood', '从火酒到费伍德森林'), [5082, 5083, 5084, 5085, 5086], L('You followed the Winterfall firewater to a Deadwood cauldron and tested its corruption.', '你循着冬泉火酒找到死木蒸锅，又查验了其中的腐化。'),
          L('Donova asked you to deal with the Winterfall raiders, then examined a flask of their firewater. The trail went back to a cauldron in Felwood. You brought her its strange residue and samples from the corrupted creatures nearby.', '多诺瓦请你对付冬泉熊怪，又检查了一瓶它们的火酒。线索一直通向费伍德森林的一口蒸锅。你把锅里奇怪的残渣，以及附近被腐化生物的样本带给了她。')),
        chapter(L('The Runners and the Chief', '信使与酋长'), [5087, 5121, 5123, 5128], L('You intercepted the runners and brought the high chief’s log out of Winterspring.', '你截住了信使，又把酋长的日志带出冬泉谷。'),
          L('You took a shipment from the Winterfall runners and went after their high chief. His written account gave Donova something she could pass on to Kelek Skykeeper.', '你从冬泉信使手中夺走一批货物，随后去对付它们的酋长。酋长的亲笔记录，让多诺瓦有了可以转交给科雷克·望天的东西。'))
      ],
      ending(L('A Supply Line for Corruption', '腐化的补给线'), L('The runners connected trouble around Winterspring to the Deadwood in Felwood. The flask was the first clue that the two areas shared a problem.', '这些信使把冬泉谷一带的乱子，与费伍德森林的死木熊怪联系了起来。那瓶火酒是第一条线索，说明两地的问题同出一源。')),
      ['wi-threat', 'wi-firewater', 'wi-corruption'], ['jaedenar'],
      [person('donova-snowden', 1, L('Donova Snowden', '多诺瓦·雪山'), L('The witness who traced the firewater.', '追查火酒来历的见证者。'))]),

    'wildkin-of-elune': story(
      L('Attacks near Everlook and strange feathers led to an investigation of Winterspring’s wildkin.', '永望镇附近的袭击和奇怪的羽毛，引出了一场对冬泉谷枭兽的调查。'),
      [
        chapter(L('Jaron’s Wagon', '加隆的马车'), [6604, 4861, 4863, 4864], L('You followed the wreckage and brought Jaron’s belongings back.', '你循着残骸追查，帮加隆找回了他的物品。'),
          L('You followed the trail from Harlo to Jaron Stoneshaper. A damaged crate and the abandoned wagon helped you recover Jaron’s supplies and the blue-feathered amulet.', '你跟着线索从哈鲁找到加隆·石矛。破损的箱子和遗弃的马车，帮你找回了加隆的补给物资和蓝色羽毛护符。')),
        chapter(L('Ranshalla’s Altar', '兰莎尔拉的祭坛'), [3661, 978, 979, 4901, 4902], L('You accompanied Ranshalla to Elune’s altar and brought the findings to Darnassus.', '你陪兰莎尔拉前往艾露恩祭坛，又把发现带回达纳苏斯。'),
          L('Erelas studied the feathers and sent you to Ranshalla. You accompanied her through the wildkin’s territory to the Altar of Elune, then carried what you had learned back to Erelas and on to Fandral Staghelm.', '艾瑞拉斯研究了羽毛，让你去找兰莎尔拉。你陪她穿过枭兽的领地，来到艾露恩祭坛，又把所见所闻先后报告给艾瑞拉斯和范达尔·鹿盔。'))
      ],
      ending(L('The Guardians', '守护者'), L('The account of the altar puts the wildkin in the history of night elf worship. The attacks near Everlook were only one way of encountering them.', '有关祭坛的记述，把枭兽写进了暗夜精灵信仰的历史。永望镇附近的袭击，不过是人们与它们相遇的一种方式。')),
      ['guide-wildkin'], ['winterfall'],
      [person('erelas-ambersky', 2, L('Erelas Ambersky', '艾瑞拉斯·琥珀'), L('The scholar studying the wildkin’s feathers.', '研究枭兽羽毛的学者。')),
        person('ranshalla', 2, L('Ranshalla', '兰莎尔拉'), L('The priestess who guided you to Elune’s altar.', '带你前往艾露恩祭坛的女祭司。'))]),

    'onyxia-alliance': story(
      L('A dragonkin attack in the Burning Steppes brought Marshal Windsor’s evidence back to Stormwind.', '燃烧平原的一场黑龙袭击，让温德索尔元帅的证据重新回到暴风城。'),
      [
        chapter(L('The True Masters', '真正的主人'), [4182, 4183, 4184, 4185, 4186, 4223, 4224],
          L('You took the frontier report to Stormwind and learned why Maxwell wanted Marshal Windsor found.', '你把边境的报告带到暴风城，又得知麦克斯韦尔为何要找到温德索尔元帅。'),
          L('Helendis Riverhorn sent word of the dragonkin through Lakeshire to Stormwind. The request for help traveled back through Magistrate Solomon to Marshal Maxwell, who pointed you toward Windsor and a lead inside Blackrock Depths.', '赫林迪斯·河角把黑龙来袭的消息，经由湖畔镇送往暴风城。求援的请求又经所罗门镇长传回麦克斯韦尔元帅那里。他让你去寻找温德索尔，并给了你一条通往黑石深渊的线索。')),
        chapter(L('The Marshal in the Cells', '牢中的元帅'), [4241, 4242, 4264, 4282, 4322],
          L('You found Windsor, recovered his evidence and helped him escape Blackrock Depths.', '你找到温德索尔，取回了他的证据，又帮他逃出黑石深渊。'),
          L('Windsor was still in a Dark Iron cell. A crumpled note gave him reason to reopen the case. You recovered his lost papers and helped him fight his way out of the prison.', '温德索尔还关在黑铁矮人的牢房里。一张弄皱的便笺，让他有了重启旧案的理由。你找回他遗失的情报，又帮他从监狱里杀了出去。')),
        chapter(L('The Great Masquerade', '潜藏者'), [6402, 6403],
          L('You walked with Windsor into Stormwind Keep, where Lady Prestor’s disguise fell.', '你与温德索尔一同走进暴风要塞，普瑞斯托女士的伪装就此揭穿。'),
          L('You met Windsor at Stormwind’s gates and followed him to the Keep. The confrontation revealed Lady Katrana Prestor as Onyxia. Windsor fell, and Bolvar was freed from the enchantment that had held him.', '你在暴风城的城门口与温德索尔会合，随他走向要塞。一番对质之下，卡特拉娜·普瑞斯托女士原形毕露，她就是奥妮克希亚。温德索尔倒下了，伯瓦尔则从束缚他的迷咒中解脱出来。')),
        chapter(L('The Dragon’s Eye', '巨龙之眼'), [6501, 6502, 7495, 7496],
          L('You pursued the Drakefire Amulet and eventually brought proof of Onyxia’s defeat to Stormwind.', '你踏上寻找龙火护符的路，最终把击败奥妮克希亚的证据带回暴风城。'),
          L('The broken medallion sent you to Haleh in Winterspring. The blood of a black dragon champion gave her what she needed for the Drakefire Amulet. After facing Onyxia in her lair, you brought her head to Bolvar.', '破碎的徽章把你引向冬泉谷的哈尔琳。一名黑龙勇士的鲜血，让她得以制成龙火护符。你在奥妮克希亚的巢穴与她交战，然后把她的头颅带给了伯瓦尔。'))
      ],
      ending(L('Windsor’s Evidence', '温德索尔的证据'), L('Windsor’s warning connects the dragonkin on Stormwind’s frontier to the power behind its court. The amulet takes the story from exposing Onyxia to entering her lair.', '温德索尔的警告，把暴风城边境的黑龙与宫廷背后的势力连在了一起。护符则让故事从揭穿奥妮克希亚，走向闯入她的巢穴。')),
      ['bs-menace', 'bs-jail', 'guide-masquerade', 'ul-onyxia'], ['unsent-letter', 'missing-diplomat', 'alcaz-prison'],
      [person('marshal-windsor', 2, L('Marshal Windsor', '温德索尔元帅'), L('The prisoner who carried the evidence against Lady Prestor.', '身陷牢狱、握有普瑞斯托女士罪证的人。')),
        person('katrana-prestor', 3, L('Lady Katrana Prestor', '卡特拉娜·普瑞斯托女士'), L('The royal adviser whom Windsor exposed.', '被温德索尔揭穿的王室顾问。')),
        person('haleh', 4, L('Haleh', '哈尔琳'), L('The blue dragon who helped attune the amulet.', '帮你完成护符调谐的蓝龙。'))]),

    'princess-moira': story(
      L('Magni believed his daughter was a captive in Blackrock Depths. Kharan Mighthammer had seen more of what happened.', '麦格尼相信女儿被囚禁在黑石深渊。卡兰·巨锤却亲眼见过更多内情。'),
      [
        chapter(L('The Smoldering Ruins', '余烬中的废墟'), [3702, 3701], L('You studied the old city and brought its relics to the royal historian.', '你探查了古城，把其中的遗物带给皇家历史学家。'),
          L('Royal Historian Archesonus sent you to the ruined city of Thaurissan to collect relics. The work led back to Ironforge and to Magni’s concern about his daughter.', '皇家历史学家阿克瑟努斯派你前往索瑞森城的废墟，收集遗物。这项工作把你带回铁炉堡，也让你得知麦格尼对女儿的忧虑。')),
        chapter(L('Kharan’s Tale', '卡兰的故事'), [4341, 4342, 4361], L('You heard Kharan’s account in Blackrock Depths and took it to King Magni.', '你在黑石深渊听了卡兰的讲述，又转告给国王麦格尼。'),
          L('You found Kharan Mighthammer incarcerated in the Depths. His account of the attack and Moira’s capture gave Magni a reason to send you to the emperor’s chamber.', '你在黑石深渊找到了被囚禁的卡兰·巨锤。他讲述了那场袭击和茉艾拉被俘的经过，麦格尼因此决定派你前往大帝的厅堂。')),
        chapter(L('Moira’s Answer', '茉艾拉的回答'), [4362, 4363], L('You defeated Dagran and took Moira’s response back to her father.', '你击败了达格兰，把茉艾拉的回应带给她的父亲。'),
          L('You faced Emperor Dagran Thaurissan at Magni’s request. Moira survived the fight and made clear she had wanted a life with Dagran. You brought that answer back to Ironforge.', '你应麦格尼的请求，与达格兰·索瑞森大帝交战。茉艾拉活了下来，并且说得很清楚：她本就想与达格兰共度一生。你把这个回答带回了铁炉堡。'))
      ],
      ending(L('The Rescue Magni Expected', '麦格尼期待的营救'), L('Magni sent you in believing he knew why Moira stayed. Her answer exposed a rift between father and daughter that victory over the Dark Iron emperor could not resolve.', '麦格尼派你去时，以为自己知道茉艾拉为何留下。她的回答，却揭开了父女之间的裂痕。即使战胜了黑铁大帝，这道裂痕也无法弥合。')),
      ['guide-moira', 'clans'], [],
      [person('magni', 1, L('King Magni Bronzebeard', '国王麦格尼·铜须'), L('The king who asked you to bring his daughter home.', '请你带女儿回家的国王。')),
        person('moira-bronzebeard', 2, L('Princess Moira Bronzebeard', '铁炉堡公主茉艾拉·铜须'), L('Magni’s daughter, who gave her own account of her marriage.', '麦格尼的女儿，亲口讲述了自己的婚姻。'))]),

    darrowshire: story(
      L('A child in a ruined village asked you to find her doll. That errand opened a way back to the battle that killed her family.', '废弃的村庄里，一个孩子请你找回她的洋娃娃。这份托付，打开了一条路，通往夺走她家人的那场战斗。'),
      [
        chapter(L('Pamela’s Doll', '帕米拉的洋娃娃'), [5142, 5149, 5241, 5152, 5153], L('You put Pamela’s doll back together and found the relatives who remembered her father.', '你把帕米拉的洋娃娃拼好，又找到了还记得她父亲的亲人。'),
          L('You found Pamela Redpath among the ruins and recovered the pieces of her doll. Following her family’s trail took you to Carlin and Marlene. Joseph’s wedding ring then brought you to a historian called Chromie.', '你在废墟中见到帕米拉·雷德帕斯，找回了洋娃娃的碎片。你循着她家人的线索找到卡林和玛莱恩。约瑟夫的结婚戒指，又把你带到一位名叫克罗米的历史学家面前。')),
        chapter(L('The Annals and the Relics', '史书与遗物'), [5211, 5154, 5210, 5168, 5181, 5206, 5941],
          L('You gathered the records and relics Chromie needed to bring back the battle.', '你收集了克罗米重现那场战斗所需的记录和遗物。'),
          L('You helped Carlin with the spirits of Darrowshire and recovered the annals for Chromie. The defenders’ belongings and relics of the Scourge carried details of the old battle back to her.', '你帮卡林安抚达隆郡居民的灵魂，又为克罗米找回了史书。守卫者的遗物与天灾军团的物品，让她得以还原那场旧日战斗的细节。')),
        chapter(L('The Battle Again', '重历战斗'), [5721], L('You fought through the memory of Darrowshire and returned to Pamela.', '你在记忆中为达隆郡而战，又回到帕米拉身边。'),
          L('Chromie gave you a way to enter the battle’s memory. You fought alongside the defenders and faced the corrupted Joseph Redpath, then went back to Pamela with her father’s spirit released.', '克罗米让你得以进入那场战斗的记忆。你与守卫者并肩作战，直面堕落的约瑟夫·雷德帕斯，随后带着她父亲得到解脱的灵魂，回到帕米拉身边。'))
      ],
      ending(L('A Place for Joseph', '约瑟夫的归宿'), L('The battle gives the Redpaths something that the letter of the old account could never provide. Joseph’s spirit could return to his daughter.', '这场战斗给了雷德帕斯一家史书永远给不了的东西。约瑟夫的灵魂，终于可以回到女儿身边。')),
      ['ep-doll', 'ep-battle', 'ep-redpath'], ['scourge-cauldrons'],
      [person('pamela-redpath', 1, L('Pamela Redpath', '帕米拉·雷德帕斯'), L('The child waiting in Darrowshire.', '在达隆郡等待的孩子。')),
        person('chromie', 1, L('Chromie', '克罗米'), L('The historian who opened the way back into the battle.', '为你打开重历战斗之路的历史学家。')),
        person('carlin-redpath', 1, L('Carlin Redpath', '卡林·雷德帕斯'), L('Pamela’s uncle, who helped recover the battle’s relics.', '帕米拉的叔叔，帮忙找回了战斗遗物。'))]),

    'tirion-fordring': story(
      L('An exile by the river trusted you with memories he hoped would bring his son home.', '河畔的一名流亡者，把往事托付给你，盼着它们能带儿子回家。'),
      [
        chapter(L('The Man at the River', '河边的人'), [5542, 5543, 5544, 5742], L('After you helped Tirion survive in the Plaguelands, he told you why he lived in exile.', '你帮提里奥在瘟疫之地活了下来，他便告诉你自己为何流亡。'),
          L('You hunted the diseased animals around Tirion’s refuge. He told you how he lost his place in the Silver Hand and how his son Taelan came to hold rank in the Scarlet Crusade.', '你在提里奥的栖身之处附近，猎杀染病的动物。他向你讲述自己如何失去白银之手的地位，儿子泰兰又如何成了血色十字军的高官。')),
        chapter(L('Of Love and Family', '爱与家庭'), [5781, 5845, 5846, 5848], L('You recovered the hammer, the mark of honor and the family portrait.', '你找回了战锤、荣耀的象征和那幅家族画像。'),
          L('Tirion asked you to recover objects that Taelan might recognize. You found the hammer and the symbol of lost honor. Artist Renfray told you where to seek the family portrait, which you brought back from Stratholme.', '提里奥请你寻找泰兰也许认得的东西。你找到了战锤，以及失落荣耀的象征。画家瑞弗蕾告诉你去哪里寻找家族画像，你又从斯坦索姆把它带了回来。')),
        chapter(L('The Road out of Hearthglen', '离开壁炉谷的路'), [5862, 5944], L('You reached Taelan in disguise and tried to get him out of Hearthglen.', '你乔装见到泰兰，想把他带出壁炉谷。'),
          L('Myranda’s disguise let you reach Taelan with the reminders of his family. He decided to leave the Crusade, but Isillien intercepted him. Tirion arrived too late to save his son.', '麦兰达的幻象，让你带着家人的信物来到泰兰面前。他决意离开血色十字军，却遭伊森利恩拦截。提里奥赶到时，已经救不回儿子了。'))
      ],
      ending(L('What Taelan Chose', '泰兰的选择'), L('The keepsakes changed Taelan’s mind. The last road out of Hearthglen made his choice public, and Tirion was left to reckon with what it cost.', '这些信物改变了泰兰的心意。走上离开壁炉谷的最后一段路，等于公开了他的选择，而提里奥只能独自面对它的代价。')),
      ['ep-family', 'wp-order'], ['darrowshire'],
      [person('tirion-fordring', 1, L('Tirion Fordring', '提里奥·弗丁'), L('The exiled paladin trying to reach his son.', '流亡在外的圣骑士，想与儿子重逢。')),
        person('taelan-fordring', 1, L('Taelan Fordring', '泰兰·弗丁'), L('Tirion’s son and a highlord of the Scarlet Crusade.', '提里奥的儿子，血色十字军的大领主。')),
        person('myranda', 3, L('Myranda the Hag', '巫女麦兰达'), L('The illusionist who got you into Hearthglen.', '帮你混入壁炉谷的幻术师。'))]),

    blightcaller: story(
      L('SI:7 had lost agents in the Eastern Plaguelands while following a name from the old Alliance.', '军情七处追查一个旧联盟时代的名字，却在东瘟疫之地失去了几名特工。'),
      [
        chapter(L('Honor the Dead', '逝者的荣耀'), [6182, 6183, 6184], L('You heard the account of the lost agents and joined Flint Shadowmore in the Plaguelands.', '你听说了殉职特工的事，又到瘟疫之地与弗林特·沙多摩尔会合。'),
          L('Bolvar sent you to Mathias Shaw. After hearing about the dead and paying your respects, you carried the investigation to Flint Shadowmore near the Plaguelands.', '伯瓦尔让你去见马迪亚斯·肖尔。听过死者的事迹、致以敬意之后，你带着调查任务来到瘟疫之地附近，与弗林特·沙多摩尔会合。')),
        chapter(L('The Blightcaller', '凋零者'), [6185, 6186, 6187], L('You recovered the agents’ insignia, identified the Blightcaller and reported to Bolvar.', '你找回了特工的徽章，查明了凋零者的身份，并向伯瓦尔报告。'),
          L('You found the insignia of Rutger, Fredo and Turyen and uncovered Nathanos Blightcaller. Flint sent you back to Bolvar with the discovery, and the highlord eventually sent you against Nathanos himself.', '你找到拉戈尔、弗雷多和特伊恩的徽章，也揭开了纳萨诺斯·凋零者的身份。弗林特让你把发现报告给伯瓦尔。最后，公爵派你去对付纳萨诺斯本人。'))
      ],
      ending(L('The Ranger of Marris Stead', '玛瑞斯农场的游侠'), L('The threat SI:7 uncovered was Nathanos, the former ranger of the Alliance who now served the Forsaken. His old home was still the place to find him.', '军情七处查出的威胁，正是纳萨诺斯。他曾是联盟的游侠，如今为被遗忘者效力。要找他，去他的旧居就行。')),
      ['guide-blightcaller'], ['alcaz-prison'],
      [person('mathias-shaw', 1, L('Mathias Shaw', '马迪亚斯·肖尔'), L('The head of SI:7, whose agents had been lost.', '军情七处的首领，他的特工在此失踪。')),
        person('flint-shadowmore', 1, L('Flint Shadowmore', '弗林特·沙多摩尔'), L('The Alliance contact near the Plaguelands.', '瘟疫之地附近的联盟联络人。')),
        person('nathanos', 2, L('Nathanos Blightcaller', '纳萨诺斯·凋零者'), L('The ranger uncovered during the investigation.', '调查中现出真面目的游侠。'))]),

    'twilight-lexicon': story(
      L('The Cenarion Circle found objects in Silithus that only someone inside the Twilight’s Hammer knew how to read.', '塞纳里奥议会在希利苏斯发现了一些物品，只有暮光之锤内部的人才读得懂。'),
      [
        chapter(L('The Deserter', '叛逃者'), [8284, 8285], L('You collected Twilight tablets and tracked down Hermit Ortell.', '你收集了暮光石板，又找到隐士奥泰尔。'),
          L('Geologist Larksbane asked you to collect the fragments the Twilight cultists carried. She sent you to Ortell, a deserter who could help make sense of them.', '地质学家拉克斯班请你收集暮光教徒携带的石板碎片。她又让你去找奥泰尔，一名能帮忙解读碎片的叛逃者。')),
        chapter(L('The Lexicon', '暮光词典'), [8279, 8287, 8323], L('You pieced together the lexicon and carried Ortell’s warning to Cenarion Hold.', '你拼齐了词典，又把奥泰尔的警告带到塞纳里奥要塞。'),
          L('You brought Ortell the three chapters of the Twilight Lexicon. The work led him to send a warning to Commander Mar’alith. The hermit continued to study the cult’s encrypted texts.', '你把暮光词典的三章带给奥泰尔。他从中得出的结论，让他向指挥官玛尔利斯发出了警告。这位隐士，仍在继续研究教派的密文。'))
      ],
      ending(L('Beyond the Encampments', '营地之外'), L('The fragments pointed to a purpose larger than holding camps in the desert. Ortell gave Cenarion Hold a way to understand what the cult was preparing.', '这些碎片说明，暮光教徒图谋的，远不止守住沙漠里的几座营地。奥泰尔让塞纳里奥要塞有了看懂其谋划的办法。')),
      ['guide-lexicon', 'si-classic'], ['riverglades-twilight', 'southwind'],
      [person('hermit-ortell', 1, L('Hermit Ortell', '隐士奥泰尔'), L('The deserter who could read the cult’s records.', '能读懂教派记录的叛逃者。'))]),

    southwind: story(
      L('The Cenarion Circle followed a trail from Moonglade to a ruined village in Silithus.', '塞纳里奥议会循着一条线索，从月光林地追查到希利苏斯一座荒废的村庄。'),
      [
        chapter(L('The Village and the Tower', '村庄与高塔'), [6762, 1124, 1125, 1126],
          L('You reached Layo Starstrike, confronted the spirits in Southwind and found a silithid object in the tower.', '你找到了莱耶·星击，面对了南风村的灵魂，又在塔中发现了异种虫物体。'),
          L('Rabine Saturna sent you to Layo Starstrike in Silithus. You found the spirits of druids and sentinels at Southwind Village and brought back a strange object from the hive in its tower.', '拉比恩·萨图纳派你到希利苏斯去见莱耶·星击。你在南风村遇见了德鲁伊和哨兵的亡魂，又从塔中的虫巢带回了一件奇怪的物体。')),
        chapter(L('Under the Chitin', '壳中的东西'), [6844, 6845, 1185], L('You brought the evidence to Umber and helped uncover an older part of Silithus’s history.', '你把证据带给阿姆伯尔，帮忙揭开了希利苏斯更久远的一段历史。'),
          L('Layo sent you to Umber, the archivist. The object raised questions that went beyond the infestation in the village. You took the new finding back to Rabine.', '莱耶派你去找档案管理员阿姆伯尔。这件物体引出的疑问，不止于村中的虫患。你又把新的发现带回给拉比恩。'))
      ],
      ending(L('A Record under the Ruins', '废墟下的记录'), L('The tower set an infestation in the middle of a place the night elves already remembered. The Circle’s investigation brought the two histories together.', '高塔里的虫患，出现在一处暗夜精灵本就铭记的地方。议会的调查，把这两段历史连在了一起。')),
      ['guide-southwind', 'si-classic'], ['silithid-investigation', 'twilight-lexicon'],
      [person('layo-starstrike', 1, L('Layo Starstrike', '莱耶·星击'), L('The Cenarion Circle contact who sent you into Southwind.', '派你进入南风村的塞纳里奥议会联络人。')),
        person('umber', 2, L('Umber', '档案管理员阿姆伯尔'), L('The archivist who interpreted the find.', '解读这件发现的档案管理员。'))]),

    'hyjal-hatchlings': story(
      L('On the lower slopes of Hyjal, Ketharas was looking after the life that could still be saved.', '在海加尔山的低坡上，凯萨拉斯正守护着仍能救下的生命。'),
      [
        chapter(L('Seeds and Eggs', '种子与蛋'), [94479, 95568, 95569, 93747, 93759],
          L('You brought Ketharas untainted seeds, abandoned owl eggs and supplies from the mountain.', '你为凯萨拉斯带来未受污染的种子、被遗弃的猫头鹰蛋，以及山中的补给。'),
          L('A loose cog brought you to Ketharas. Among his requests were seeds that had escaped corruption and owl eggs left behind in old nests. He planned to hatch the eggs and release the birds when the slopes could support them.', '一枚松动的齿轮，把你带到了凯萨拉斯面前。他托你寻找逃过腐化的种子，还有遗落在旧巢里的猫头鹰蛋。他打算先把蛋孵化，等山坡重新适宜生存，再把鸟儿放归。')),
        chapter(L('The Workshop and the Ancients', '工坊与古树'), [96796, 95611, 90487],
          L('You met Kaylaena at the workshop and followed Ketharas’s lead to Fraxinus.', '你在工坊见到凯莱娜，又按凯萨拉斯的指引找到了梣木。'),
          L('Your work took you to Kaylaena’s workshop and into the rites the caretakers still observed. Ketharas then sent you to Fraxinus, one of the ancients whose help the mountain needed.', '你的任务，把你带到凯莱娜的工坊，也让你见识了照料者们仍在奉行的仪式。凯萨拉斯随后让你去找梣木，这是大山需要求助的古树之一。'))
      ],
      ending(L('A Mountain That Could Recover', '能够复苏的大山'), L('Ketharas was planning for Hyjal after the fighting. Keeping a generation of owls alive and saving untainted seeds left something to return to the slopes.', '凯萨拉斯考虑的，是战后的海加尔山。留住一代猫头鹰，保住未受污染的种子，山坡将来便有可以重新生长的东西。')),
      ['guide-hatchlings', 'hy-forever'], ['hyjal-dying-god', 'hyjal-siege'],
      [person('ketharas', 1, L('Ketharas', '凯萨拉斯'), L('The caretaker who took in the abandoned eggs.', '收留被遗弃鸟蛋的照料者。')),
        person('kaylaena-springwhisper', 2, L('Kaylaena Springwhisper', '凯莱娜·春语'), L('The engineer working on the lower slopes.', '在低坡上工作的工程师。'))]),

    'hyjal-dying-god': story(
      L('A dying Wild God left you a staff. Someone on Hyjal had learned how to take the power it could hold.', '一位垂死的荒野之神，留给你一根法杖。海加尔山上有人，已学会夺取它所能容纳的力量。'),
      [
        chapter(L('The Staff and the Crow', '法杖与乌鸦'), [96321, 96131, 92612, 96209, 95006, 93773],
          L('The staff led from Velician and the Curious Crow to a vision of stolen power.', '法杖把你从维利西安和好奇的乌鸦那里，引向一幕力量失窃的幻象。'),
          L('You found Velician dying beside the path and took the staff to the Curious Crow. Ketharas brought Moonglade into the search. There, Dendrite Starblaze and Orokai helped you see Ve’han Talongrasp’s part in stealing a Wild God’s power.', '你在小径旁发现了垂死的维利西安，把法杖带给好奇的乌鸦。凯萨拉斯又让月光林地加入寻找线索的行列。在那里，德迪利特·星焰和奥洛凯帮你看清了维罕·攫爪在窃取荒野之神力量一事中扮演的角色。')),
        chapter(L('Up the Mountain', '登上高山'), [92171, 96930, 92500, 96931, 96939, 96964, 96978],
          L('You took the crow’s lead up Hyjal and sought allies among the Wild Gods.', '你循着乌鸦的指引登上海加尔山，在荒野之神中寻找盟友。'),
          L('Ketharas and the crow sent you to allies higher on Hyjal. You dealt with Skylord Omnuron and met Jereman, whose leads brought you to Marrosis, Renalard and Kala’th.', '凯萨拉斯和乌鸦让你去海加尔山高处寻找盟友。你与啸天者欧穆隆打过交道，又见到了杰雷曼，他的线索把你引向玛罗西斯、雷纳拉德和卡拉什。')),
        chapter(L('Power for the Staff', '为法杖注入力量'), [92317, 96957, 92335, 96971, 93617, 90647],
          L('You collected what Hyjal’s guardians needed and brought the Staff of the Mountain to Tiala.', '你收集了海加尔守护者所需的东西，把山岳法杖带给蒂亚拉。'),
          L('You recovered a drop of stolen life and brought Renalard ashes from Azgalor’s remains. After following the guardians’ requests through the slopes, you took the Staff of the Mountain to Tiala Whitemane.', '你找回了一滴被窃取的生命，又把阿兹加洛遗骸化成的灰烬带给雷纳拉德。你在山坡上逐一完成守护者的请求，然后把山岳法杖带给蒂亚拉·白鬃。')),
        chapter(L('Ve’han’s Fall', '维罕之陨'), [92169, 92833, 93848],
          L('You turned the staff on Ve’han, stripped away his stolen power and reported back to Ketharas.', '你用法杖对付维罕，剥去他窃取的力量，然后向凯萨拉斯复命。'),
          L('At Nordrassil Lodge, you used the staff to strip away the power protecting Ve’han. Tiala sent word of his defeat with you to Ketharas.', '在诺达希尔小屋，你用法杖剥去了保护维罕的力量。蒂亚拉让你把他战败的消息，带给凯萨拉斯。'))
      ],
      ending(L('The Blackthorne Pact', '黑棘契约'), L('Ve’han’s defeat gave the Guardians of Hyjal time to shore up the summit. Tiala warned that his master, the Wild King, still threatened the Wild Gods.', '维罕战败，让海加尔守护者赢得了巩固山顶防线的时间。但蒂亚拉警告说，他的主人狂野之王，仍威胁着荒野之神。')),
      ['guide-dying-god', 'hy-ashes', 'guide-vehan'], ['hyjal-hatchlings', 'hyjal-siege'],
      [person('ketharas', 1, L('Ketharas', '凯萨拉斯'), L('The caretaker who sought help from Moonglade.', '向月光林地求援的照料者。')),
        person('curious-crow', 1, L('Curious Crow', '好奇的乌鸦'), L('The bird Velician sent you to find.', '维利西安让你去寻找的鸟儿。')),
        person('vehan-talongrasp', 1, L('Ve’han Talongrasp', '维罕·攫爪'), L('The druid whose theft Orokai revealed.', '奥洛凯揭露其窃取之举的德鲁伊。')),
        person('tiala-whitemane', 3, L('Tiala Whitemane', '蒂亚拉·白鬃'), L('The guardian who helped turn the staff against Ve’han.', '帮忙用法杖对付维罕的守护者。'))]),

    'hyjal-siege': story(
      L('A fel chimaera ranged over Hyjal’s slopes. Kaylaena thought an old glaive thrower might give her a shot at it.', '一头邪能奇美拉在海加尔山坡上游荡。凯莱娜认为，一架旧投刃车或许能给她一次出手的机会。'),
      [
        chapter(L('Tools for the Defenders', '守卫者的工具'), [92008, 92533, 93407, 92009, 93127, 93547],
          L('You brought materials up to Hyjal and helped its defenders prepare for the fighting.', '你把物资送上海加尔山，帮守卫者备战。'),
          L('You arranged for Nami’s shipment to reach Kaylaena and helped Toron and Tiala collect equipment for their work. On the summit, Tiala was also organizing its defenses.', '你设法让努米的货物送到凯莱娜手中，又帮托隆和蒂亚拉收集他们需要的器材。在山顶，蒂亚拉也在布置防务。')),
        chapter(L('The Drum on the Ridge', '山脊上的鼓'), [92011, 92328, 92329, 93444],
          L('You helped repair Kaylaena’s glaive thrower, drew Ghansurok into range and later brought back its heart.', '你帮凯莱娜修好投刃车，把甘苏罗克引进射程，后来又带回了它的心脏。'),
          L('You scavenged parts and helped Kaylaena get the glaive thrower working. The drum brought Ghansurok within range, but the chimaera survived the encounter. Later, at Fayran’s request, you baited it with nightsaber meat and brought back its heart.', '你搜集零件，帮凯莱娜让投刃车重新运转。鼓声把甘苏罗克引进了射程，但这头奇美拉活了下来。后来，你应费兰的请求，用夜刃豹的肉把它引出来，带回了它的心脏。'))
      ],
      ending(L('Safer Skies', '更安全的天空'), L('The shot on the ridge drove Ghansurok off for a time. The final hunt removed a threat to both Hyjal’s wildlife and those flying to the mountain.', '山脊上的那一击，暂时赶走了甘苏罗克。最后的猎杀，则为海加尔山的野生动物，以及飞往这座山的人，除去了一大威胁。')),
      ['guide-drum', 'guide-ghansurok'], ['hyjal-dying-god'],
      [person('kaylaena-springwhisper', 1, L('Kaylaena Springwhisper', '凯莱娜·春语'), L('The engineer who restored the glaive thrower.', '修复投刃车的工程师。')),
        person('tiala-whitemane', 1, L('Tiala Whitemane', '蒂亚拉·白鬃'), L('One of the guardians preparing the summit defenses.', '负责布置山顶防务的守护者之一。'))]),
  };

  const sections = [
    { title: L('38–39 Riverglades', '38–39 河林'), storyIds: ['sunnyglade', 'marshal-ryan', 'riverglades-twilight', 'sunken-temple'] },
    { title: L('39–40 Alterac / Arathi', '39–40 奥特兰克 / 阿拉希'), storyIds: ['alterac-syndicate', 'myzrael', 'new-plague', 'drowned-city', 'sunken-temple'] },
    { title: L('40–41 Dustwallow Marsh / Razorfen Downs', '40–41 尘泥沼泽 / 剃刀高地'), storyIds: ['razorfen-downs', 'missing-diplomat'] },
    { title: L('41–42 Badlands', '41–42 荒芜之地'), storyIds: ['badlands-excavation', 'myzrael'] },
    { title: L('42–44 Stranglethorn Vale / Swamp of Sorrows', '42–44 荆棘谷 / 悲伤沼泽'), storyIds: ['bloodsail', 'kurzen', 'drowned-city', 'welcome-to-the-jungle', 'cortello', 'alterac-syndicate'] },
    { title: L('44–46 Riverglades / Krol’dok', '44–46 河林 / 克罗多克'), storyIds: ['riverglades-twilight', 'marshal-ryan', 'sunnyglade', 'riverglades-privateers'] },
    { title: L('46 Uldaman', '46 奥达曼'), storyIds: ['uldaman-discs', 'badlands-excavation'] },
    { title: L('46–47 Tanaris / Zul\'Farrak', '46–47 塔纳利斯 / 祖尔法拉克'), storyIds: ['mosharu', 'cortello', 'sharpbeak'] },
    { title: L('47–48 Feralas', '47–48 菲拉斯'), storyIds: ['missing-courier', 'feathermoon', 'equinex'] },
    { title: L('48–49 Tanaris / Hinterlands', '48–49 塔纳利斯 / 辛特兰'), storyIds: ['sharpbeak', 'silithid-investigation', 'sunken-temple', 'noggenfogger', 'cortello'] },
    { title: L('49–50 Tanaris / Un’Goro', '49–50 塔纳利斯 / 安戈洛'), storyIds: ['silithid-investigation', 'noggenfogger', 'linken', 'sunken-temple'] },
    { title: L('50 Stranglethorn Vale', '50 荆棘谷'), storyIds: ['bloodsail', 'oox', 'sunken-temple'] },
    { title: L('50–51 Searing Gorge', '50–51 灼热峡谷'), storyIds: ['torch-retribution'] },
    { title: L('51 Blasted Lands', '51 诅咒之地'), storyIds: ['rakh-likh'] },
    { title: L('51–52 Western Plaguelands', '51–52 西瘟疫之地'), storyIds: ['scourge-cauldrons', 'janice-felstone', 'arcane-runes', 'sharpbeak'] },
    { title: L('52 Felwood', '52 费伍德森林'), storyIds: ['jaedenar', 'silithid-investigation', 'wildkin-of-elune'] },
    { title: L('52–53 Feralas / Maraudon', '52–53 菲拉斯 / 玛拉顿'), storyIds: ['maraudon', 'equinex', 'linken'] },
    { title: L('53 Azshara', '53 艾萨拉'), storyIds: ['alcaz-prison', 'arcane-runes', 'jaedenar'] },
    { title: L('53–54 Un’Goro Crater', '53–54 安戈洛环形山'), storyIds: ['ungoro-pylons', 'silithid-investigation', 'noggenfogger'] },
    { title: L('54–55 Felwood / Winterspring', '54–55 费伍德森林 / 冬泉谷'), storyIds: ['jaedenar', 'winterfall', 'linken', 'wildkin-of-elune'] },
    { title: L('55–56 Winterspring', '55–56 冬泉谷'), storyIds: ['winterfall', 'wildkin-of-elune'] },
    { title: L('56–57 Burning Steppes / Blackrock Depths', '56–57 燃烧平原 / 黑石深渊'), storyIds: ['onyxia-alliance', 'princess-moira', 'alcaz-prison', 'sunken-temple', 'blightcaller', 'torch-retribution'] },
    { title: L('57–59 Western / Eastern Plaguelands', '57–59 西瘟疫之地 / 东瘟疫之地'), storyIds: ['darrowshire', 'tirion-fordring', 'scourge-cauldrons', 'blightcaller', 'janice-felstone'] },
    { title: L('59 Winterspring / Silithus part 1', '59 冬泉谷 / 希利苏斯（上）'), storyIds: ['twilight-lexicon', 'southwind', 'winterfall', 'linken', 'silithid-investigation', 'mosharu', 'blightcaller'] },
    { title: L('59–60 Winterspring / Silithus part 2', '59–60 冬泉谷 / 希利苏斯（下）'), storyIds: ['southwind', 'silithid-investigation', 'linken', 'wildkin-of-elune'] },
    { title: L('Level 60 Mount Hyjal', '60级 海加尔山'), storyIds: ['hyjal-dying-god', 'hyjal-hatchlings', 'hyjal-siege'] },
  ];

  root.ALLIANCE_DUNGEON_GUIDE = { sections, stories, sources };
})(globalThis);
