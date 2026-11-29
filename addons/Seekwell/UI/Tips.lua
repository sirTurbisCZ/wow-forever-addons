--[[
  Seekwell.Tips — one sentence for every checkbox / slider of the window (shown on mouse-over by UI/Window.lua).
  Keyed by the widget label. Every option applies at once; none needs /reload (a tip that does would end with "Needs /reload.").
]]

Seekwell = Seekwell or {}

Seekwell.Tips = {
  -- Settings > Basic
  ["Show the minimap button"] = "Shows the round Seekwell button at the minimap (left-click the browser, right-click these settings).",
  ["\"Drops from\" lines on item tooltips"] = "Adds up to a few \"Seekwell: <mob> 12.5 %\" lines to item tooltips.",
  ["Tooltip sources"] = "How many \"Drops from\" lines an item tooltip gets (1 to 5).",
  ["Show \"Seekwell: wishlist 3/20\" on tooltips of wishlist items"] = "Adds a gold line to tooltips of items on your wishlist: how many you have of how many you want.",
  ["Wishlist: leave items I already own out of alerts and hunts"] = "Items you already own enough of are ticked and no longer trigger alerts, hunts or the zone summary.",
  ["Alerts on"] = "Turns every alert toast off or on (wanted mobs, wanted drops, wanted items up for roll).",
  ["Remind me of wishlist items when I enter a dungeon"] = "Prints one chat line with the wishlist items that drop in the dungeon you enter (needs ForeverDungeonJournal); click an item in it to open it.",
  -- Settings > Advanced
  ["Skip ours when the tooltip already has a \"Drops from\" list"] = "Does not add Seekwell lines to an item tooltip that already shows a \"Drops from\" list from another addon.",
  ["Include Classic estimates (Tinny's Classic data)"] = "Also shows estimated drop rates from the original Classic data (marked as estimates, grey) next to measured Forever ones.",
  ["Hide quest items in drop lists"] = "Leaves quest items out of the target panel and the mob drop lists.",
  ["Learn drops from my loot windows"] = "Remembers which mob dropped which item (item ids, kill counts and zone only) each time you open a loot window.",
  ["Share learned data with group / guild"] = "Off by default; when on, sends your learned drop totals (no names or positions) to your party / raid and guild.",
  ["Also nameplates (more events)"] = "Also checks nameplates for wanted mobs; this reacts to more game events, so leave it off if you do not need it.",
  ["Use the ForeverDB data addon (about 60-100 MB of memory once loaded)"] = "Reads the optional ForeverDB data addon when it is installed; it uses about 60-100 MB of memory once loaded (same as /sw fdb on/off).",
  ["Map spot grouping (yards)"] = "Map spots of one mob closer together than this many yards are merged into one pin with a number.",
  ["Debug output in chat"] = "Prints extra diagnostic lines in chat and reports errors there (same as /sw dev on/off).",
  -- Learned / Zone
  ["Learn vendors from merchant windows"] = "Remembers what each merchant sells when you open a merchant window (item ids only).",
  ["Learn quests and their item rewards"] = "Remembers quest reward items when you open a quest reward window (item ids only).",
  -- Sharing
  ["Party / raid"] = "Send and accept shared learned data in your party or raid.",
  ["Guild"] = "Send and accept shared learned data in your guild.",
  -- Alerts
  ["Wanted mob: target / mouseover"] = "A toast when a mob that drops a wishlist item (or a wanted mob) is your target or under the mouse.",
  ["Wanted drop: \"Got <item>\""] = "A toast when a wishlist item reaches you from your own loot, a reward, a craft or a won roll.",
  ["Remove from wishlist when looted"] = "Takes an item off your wishlist as soon as you loot it.",
  ["Play a sound"] = "Plays a short sound with every alert toast.",
  ["Once per mob every (s)"] = "A wanted-mob toast for the same mob repeats at most this often, in seconds.",
  -- Map
  ["Show pins on the world map"] = "Shows mob spots, dungeon entrances and merged spots as pins on the world map.",
  ["Show pins on the minimap (only while hunting)"] = "Shows the pins of the current hunt on the minimap.",
  ["Minimum drop %"] = "Hides map pins of mobs whose drop chance is below this percentage.",
  -- Forever
  ["Use ForeverDungeonJournal (dungeon bosses, quest rewards, entrances)"] = "Reads the ForeverDungeonJournal addon (when it is loaded) for dungeons, bosses, quest rewards and entrances.",
  ["Search: Forever content only (/sw forever on/off)"] = "The Search page lists only content that is new in Forever.",
  ["Learn dungeon entrances (a position read every 5 s while outdoors)"] = "Remembers where you entered a dungeon from your last outdoor position (one cheap position read every 5 seconds outdoors).",
  -- Search filters
  ["Only with known location"] = "Lists only results that have a known place on the map.",
  ["Only wishlist"] = "Lists only items on your wishlist.",
  ["Pin the selection on the map"] = "The map pins follow whatever you select in the list.",
  ["Min drop %"] = "Hides item and mob sources whose best drop chance is below this percentage.",
  ["Forever content only"] = "Lists only content that is new in Forever.",
}
