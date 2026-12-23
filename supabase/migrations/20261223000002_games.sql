-- The five games from the original loader (v8). Edit them later in Admin > Scripts.
with g (slug, name, place, universe, pc, mobile) as (values
  ('build-an-army', 'Build an Army', '85665362410523', '10777341527', 'https://raw.githubusercontent.com/NEXHUB23231/NEXHUB-ROBLOX-SCRIPT/refs/heads/main/%5B%E2%9D%84%EF%B8%8F%5D%20Build%20an%20Army!%20%20PC', 'https://raw.githubusercontent.com/NEXHUB23231/NEXHUB-ROBLOX-SCRIPT/refs/heads/main/Build%20an%20Army!%20mobile'),
  ('knife-for-animals', 'Knife For Animals', '103535523451445', null, 'https://raw.githubusercontent.com/NEXHUB23231/NEXHUB-ROBLOX-SCRIPT/refs/heads/main/Knife%20for%20animals%20PC', 'https://raw.githubusercontent.com/NEXHUB23231/NEXHUB-ROBLOX-SCRIPT/refs/heads/main/Knife%20for%20animals%20mobile'),
  ('snipe-for-animals', 'Snipe For Animals', '134649509355224', null, 'https://raw.githubusercontent.com/NEXHUB23231/NEXHUB-ROBLOX-SCRIPT/refs/heads/main/--%20NEXUSHUB%20%7C%20Snipe%20For%20Animals%20%7C%20V.01%20(PC)', 'https://raw.githubusercontent.com/NEXHUB23231/NEXHUB-ROBLOX-SCRIPT/refs/heads/main/--%20NEXUSHUB%20%7C%20Snipe%20For%20Animals%20%7C%20V.01%20MOBILE'),
  ('throw-an-egg-into-space', 'Throw An Egg Into Space', '128516664027669', null, 'https://raw.githubusercontent.com/NEXHUB23231/NEXHUB-ROBLOX-SCRIPT/refs/heads/main/EGG%20SPACE', 'https://raw.githubusercontent.com/NEXHUB23231/NEXHUB-ROBLOX-SCRIPT/refs/heads/main/EGG%20SPACE%20MOBILE'),
  ('village-incremental', 'Village Incremental', '102506532875338', null, 'https://scriptnow.net/s/vf9jby8pntwswys7', 'https://scriptnow.net/s/hyr4pz169jyqf0nj')
), s as (
  insert into public.scripts (slug, name, description, category, game_name, place_ids, universe_id, version, status)
  select slug, name, 'NEXUS menu for ' || name || ', with separate PC and mobile versions. The loader picks the right one for your device.',
         'game', name, array[place], universe, '1.0', 'published' from g
  returning id, slug
)
insert into public.script_sources (script_id, pc_url, mobile_url)
select s.id, g.pc, g.mobile from s join g using (slug);
