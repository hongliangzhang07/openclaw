-- Clear existing data and insert fresh mappings
DELETE FROM item_images;

-- Food items
INSERT OR REPLACE INTO item_images (item_id, image_url, prompt) VALUES
('f_xiabing', '/images/food/shrimp_cake.png', '水墨风格美食插画，金黄酥脆的象山虾饼，精致摆盘，米色背景'),
('f_shibing', '/images/food/shibing.png', '水墨风格美食插画，食饼筒，薄饼卷菜，精致摆盘，米色背景'),
('f_yuwan', '/images/food/fishball.png', '水墨风格美食插画，手工鱼丸汤，清汤白丸葱花点缀，米色背景'),
('f_haixianmian', '/images/food/seafood_noodle.png', '水墨风格美食插画，象山海鲜面，大碗面条配虾蟹，热气腾腾，米色背景'),
('f_maixiagao', '/images/food/maixiagao.png', '水墨风格美食插画，麦虾糕，面糊片状如虾配鲜蔬海味，砂锅，米色背景'),
('f_tangci', '/images/food/tangci.png', '水墨风格美食插画，糖糍，糯米裹黄豆粉红糖，软糯圆球，米色背景'),
('f_qingtuanzi', '/images/food/qingtuanzi.png', '水墨风格美食插画，青团子，碧绿如玉糯米团，艾草清香，米色背景'),
('f_haishenzhou', '/images/food/haishenzhou.png', '水墨风格美食插画，海参粥，砂锅慢熬粳米粥配海参，米色背景'),
('f_kaoyouyu', '/images/food/kaoyouyu.png', '水墨风格美食插画，烤鱿鱼串，炭火微焦刷酱料，夜市氛围，米色背景'),
('f_xiangshanyugeng', '/images/food/yugeng.png', '水墨风格美食插画，象山鱼羹，鲜鱼茸勾芡成羹撒蛋丝香菜，米色背景'),
('f_nianniangao', '/images/food/niangao_jiao.png', '水墨风格美食插画，年糕饺，金黄煎制年糕皮包馅，米色背景'),
('f_xunyu', '/images/food/xunyu.png', '水墨风格美食插画，熏鱼，红亮色泽油炸鱼块浸卤汁，米色背景'),
('f_donghaiyuci', '/images/food/yuci.png', '水墨风格美食插画，东海鱼鲞，剖开晾晒半干鱼，渔村晒场背景'),
('f_haixiandoufu', '/images/food/haixian_doufu.png', '水墨风格美食插画，海鲜豆腐煲，嫩豆腐配虾仁蛤蜊，砂锅，米色背景'),
('f_chaohaili', '/images/food/chao_hailuo.png', '水墨风格美食插画，炒海螺，爆炒海螺配姜葱辣椒，米色背景'),
('f_xiangshanzongzi', '/images/food/zongzi.png', '水墨风格美食插画，象山粽子，箬叶包裹三角粽，米色背景'),
('f_tudoubing', '/images/food/tudoubing.png', '水墨风格美食插画，土豆饼，金黄煎饼配葱花，米色背景'),
('f_mantoushaoxie', '/images/food/mantou_xie.png', '水墨风格美食插画，馒头烧蟹，大梭子蟹与白馒头同蒸，蟹黄流油'),
('f_haixianbaofan', '/images/food/haixian_baofan.png', '水墨风格美食插画，海鲜煲饭，砂锅米饭配虾蟹鱼贝，金黄锅巴，米色背景'),
('f_donghaiyuwan', '/images/food/yuwan_tang.png', '水墨风格美食插画，东海鱼丸汤，白色鱼丸配紫菜蛋花汤，米色背景');

-- Fish items
INSERT OR REPLACE INTO item_images (item_id, image_url, prompt) VALUES
('fi_daiyu', '/images/fish/hairtail.png', '水墨风格中国画，带鱼银色修长身体在深海游动'),
('fi_huangyu', '/images/fish/yellow_croaker.png', '水墨风格中国画，大黄鱼金色鳞片在海中游动，淡蓝水波留白'),
('fi_moyu', '/images/fish/cuttlefish.png', '水墨风格中国画，墨鱼乌贼在深海游动，喷墨姿态，水墨晕染'),
('fi_changyu', '/images/fish/pomfret.png', '水墨风格中国画，银鲳鱼体扁如盘，银色闪光，淡蓝海水'),
('fi_luyu', '/images/fish/bass.png', '水墨风格中国画，鲈鱼银白色在海中游动，淡蓝水波留白'),
('fi_shiban', '/images/fish/grouper.png', '水墨风格中国画，石斑鱼在珊瑚礁间游动，斑纹花色'),
('fi_nianyu', '/images/fish/mianfish.png', '水墨风格中国画，鮸鱼大型海鱼在海中游动，气势雄壮'),
('fi_longxia', '/images/fish/lobster.png', '水墨风格中国画，东海龙虾通体红亮威武，岩礁海底'),
('fi_suozixie', '/images/fish/crab.png', '水墨风格中国画，梭子蟹膏满黄肥，秋日海滩金色暖调'),
('fi_pipixa', '/images/fish/mantis_shrimp.png', '水墨风格中国画，皮皮虾虾蛄壳硬色彩斑斓，浅海沙底'),
('fi_duixa', '/images/fish/prawn.png', '水墨风格中国画，对虾体大肉肥粉红透明，清澈海水'),
('fi_haiman', '/images/fish/eel.png', '水墨风格中国画，海鳗体长如蛇在礁石间穿行'),
('fi_zhangyu', '/images/fish/octopus.png', '水墨风格中国画，章鱼八爪舒展灵动，珊瑚礁背景'),
('fi_hailuobo', '/images/fish/jellyfish.png', '水墨风格中国画，海蜇半透明伞状漂浮海中，梦幻光影'),
('fi_shenxianyu', '/images/fish/fairy_fish.png', '水墨风格中国画，神仙鱼通体七彩流光，月光海面，仙气飘飘');

-- Intangible heritage items
INSERT OR REPLACE INTO item_images (item_id, image_url, prompt) VALUES
('ic_yudeng', '/images/intangible/fish_lantern.png', '水墨风格插画，精美鱼灯，传统手工鱼形灯笼红色金色发光'),
('ic_yugehao', '/images/intangible/fishsong.png', '水墨风格插画，渔歌号子，渔民海上拉网齐声高歌'),
('ic_wangbian', '/images/intangible/net_weaving.png', '水墨风格插画，渔网编织，老渔民手工编织渔网'),
('ic_shipucheng', '/images/intangible/ancient_city.png', '水墨风格插画，石浦古城营造，明清建筑依山而建'),
('ic_kaiyujie', '/images/intangible/fishing_festival.png', '水墨风格插画，开渔节千帆竞发壮观场面'),
('ic_zhuyidiao', '/images/intangible/bamboo_carving.png', '水墨风格插画，竹艺雕刻匠人刀法精妙'),
('ic_haiyanzhizuo', '/images/intangible/sea_salt.png', '水墨风格插画，海盐制作盐田日晒风吹结晶'),
('ic_mazu', '/images/intangible/mazu.png', '水墨风格插画，妈祖信俗天后宫香火鼎盛');

-- Shell items
INSERT OR REPLACE INTO item_images (item_id, image_url, prompt) VALUES
('s_feiluo', '/images/shell/emerald_snail.png', '水墨风格贝壳插画，翡翠螺壳面翠绿宝光流转，沙滩背景'),
('s_shanhu', '/images/shell/coral_shell.png', '水墨风格贝壳插画，珊瑚贝粉红色珊瑚纹理'),
('s_baobeike', '/images/shell/cowrie.png', '水墨风格贝壳插画，宝贝螺光滑圆润小贝壳，沙滩'),
('s_hailuoke', '/images/shell/conch.png', '水墨风格贝壳插画，大海螺壳螺旋形优美，沙滩'),
('s_shanbei', '/images/shell/scallop.png', '水墨风格贝壳插画，扇贝壳优雅扇形放射纹理'),
('s_niujiaobei', '/images/shell/horn_shell.png', '水墨风格贝壳插画，牛角贝弯月牛角形坚硬光泽'),
('s_tianluo', '/images/shell/sky_snail.png', '水墨风格贝壳插画，天螺小巧玲珑精致螺旋纹'),
('s_zibei', '/images/shell/purple_shell.png', '水墨风格贝壳插画，紫贝罕见紫色贝壳夕阳紫光神秘'),
('s_jinsiluoke', '/images/shell/golden_snail.png', '水墨风格贝壳插画，金丝螺壳金色金丝纹路，传说级华丽'),
('s_yuanbei', '/images/shell/mandarin_shell.png', '水墨风格贝壳插画，鸳鸯贝成双心形贝壳水墨纹理');
