-- The settings on the screen of yayoi-mcm. The defaults are how the free camera moved before there were settings.
-- Item names are in English only, descriptions (help) in 5 languages, up to 2 lines of 72 narrow characters.
-- on_press is set in main.lua: the key was pressed, or chosen in the radial menu of Yayoi MCM 1.1.0.
local settings
settings = require("mcm").register {
    id = "makiyayoi.field-free-camera",
    title = "Field Free Camera", version = "1.1.0", author = "makiyayoi",
    items = {
        { name = "key", type = "key", default = "F7", title = "Start / End Key", radial = "Free Camera",
          help = { ja = "フィールドで押すとフリーカメラが始まり、もう一度押すか Esc で元に戻る\nW や Tab など、フリーカメラで使うキーにすると、戻るのは Esc だけになる",
                   en = "Press on the field to start the free camera, again (or Esc) to return\nA key the free camera uses itself, such as W or Tab, only starts it",
                   ko = "필드에서 누르면 프리 카메라가 시작되고, 다시 누르거나 Esc로 돌아옵니다\nW나 Tab처럼 프리 카메라에서 쓰는 키로 하면 Esc로만 돌아옵니다",
                   ["zh-Hans"] = "在地图上按下开启自由镜头，再按一次恢复原状 (也可按 Esc)\n若设为 W、Tab 等自由镜头使用的按键，则只能用 Esc 恢复",
                   ["zh-Hant"] = "在地圖上按下開啟自由鏡頭，再按一次恢復原狀 (也可按 Esc)\n若設為 W、Tab 等自由鏡頭使用的按鍵，則只能用 Esc 恢復" } },
        { name = "speed", type = "number", default = 100, min = 20, max = 300, step = 10, unit = "%", title = "Camera Speed",
          help = { ja = "カメラが動く速さ。速く動く・ゆっくり動くボタンの速さも一緒に変わる",
                   en = "How fast the camera moves, also with the fast and slow buttons",
                   ko = "카메라가 움직이는 속도. 빠르게·느리게 버튼의 속도도 함께 바뀝니다",
                   ["zh-Hans"] = "镜头移动的速度，加速与减速按键的速度也会一起改变",
                   ["zh-Hant"] = "鏡頭移動的速度，加速與減速按鍵的速度也會一起改變" } },
        { name = "distance", type = "number", default = 30, min = 5, max = 100, step = 5, unit = " m", title = "Maximum Distance",
          help = { ja = "主人公から離れられる距離\n遠くでは、地形や敵が粗く見えたり、出なかったりすることがある",
                   en = "How far the camera can go from you\nFar away, the land and enemies may look rough or be missing",
                   ko = "주인공에게서 떨어질 수 있는 거리\n먼 곳에서는 지형이나 적이 거칠게 보이거나 나타나지 않을 수 있습니다",
                   ["zh-Hans"] = "镜头可以离开主角的距离\n在远处，地形和敌人可能显得粗糙或不显示",
                   ["zh-Hant"] = "鏡頭可以離開主角的距離\n在遠處，地形和敵人可能顯得粗糙或不顯示" } },
        { name = "stop", type = "toggle", default = true, title = "Stop Enemies and Moon",
          help = { ja = "OFF にすると、フリーカメラの間も敵が動き、月齢が進む\n敵に触れられると戦闘になり、フリーカメラは終わる",
                   en = "Off: enemies keep moving and the moon goes on meanwhile\nIf an enemy reaches you, a battle starts and the free camera ends",
                   ko = "끄면 프리 카메라 중에도 적이 움직이고 월령이 진행됩니다\n적에게 닿으면 전투가 시작되고 프리 카메라가 끝납니다",
                   ["zh-Hans"] = "关闭后，自由镜头期间敌人仍会行动，月相也会推进\n被敌人碰到会进入战斗，自由镜头随之结束",
                   ["zh-Hant"] = "關閉後，自由鏡頭期間敵人仍會行動，月相也會推進\n被敵人碰到會進入戰鬥，自由鏡頭隨之結束" } },
    },
    on_press = function(name, pad) if name == "key" and settings.on_press then settings.on_press(pad) end end,
}
return settings
