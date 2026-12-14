-- Astrol Móveis: banco do site e do painel
-- Cole tudo no Supabase em SQL Editor → New query → Run (uma vez só).

-- 1. Quem pode mexer no painel
create table if not exists admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);
alter table admins enable row level security;

create or replace function is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from admins where user_id = auth.uid());
$$;

-- 2. Categorias (pai_id vazio = categoria principal; preenchido = subcategoria)
create table if not exists categorias (
  id bigint generated always as identity primary key,
  nome text not null,
  pai_id bigint references categorias(id) on delete cascade,
  ordem int not null default 0
);

-- 3. Trabalhos (cada peça entregue)
create table if not exists trabalhos (
  id bigint generated always as identity primary key,
  titulo text not null,
  descricao text not null default '',
  categoria_id bigint references categorias(id) on delete set null,
  ordem int not null default 0,
  publicado boolean not null default true,
  criado_em timestamptz not null default now()
);

-- 4. Fotos de cada trabalho
--    tipo: normal | antes | depois | fechado | aberto
--    antes + depois no mesmo trabalho  -> aparece em "Antes e depois"
--    fechado + aberto no mesmo trabalho -> aparece em "Abre e fecha"
create table if not exists fotos (
  id bigint generated always as identity primary key,
  trabalho_id bigint not null references trabalhos(id) on delete cascade,
  caminho text not null,
  tipo text not null default 'normal' check (tipo in ('normal','antes','depois','fechado','aberto')),
  ordem int not null default 0
);

-- 5. Cliques no site (para saber quais peças chamam mais atenção)
create table if not exists cliques (
  id bigint generated always as identity primary key,
  trabalho_id bigint references trabalhos(id) on delete cascade,
  tipo text not null check (tipo in ('whatsapp','abriu')),
  criado_em timestamptz not null default now()
);

alter table categorias enable row level security;
alter table trabalhos  enable row level security;
alter table fotos      enable row level security;
alter table cliques    enable row level security;

-- Visitantes do site: só leem o que está publicado e registram cliques
create policy "ler categorias" on categorias for select using (true);
create policy "ler trabalhos"  on trabalhos  for select using (publicado or is_admin());
create policy "ler fotos"      on fotos      for select using (exists (select 1 from trabalhos t where t.id = trabalho_id and (t.publicado or is_admin())));
create policy "registrar clique" on cliques for insert to anon, authenticated
  with check (exists (select 1 from trabalhos t where t.id = trabalho_id and t.publicado));

-- Você (admin): faz tudo
create policy "admin categorias" on categorias for all to authenticated using (is_admin()) with check (is_admin());
create policy "admin trabalhos"  on trabalhos  for all to authenticated using (is_admin()) with check (is_admin());
create policy "admin fotos"      on fotos      for all to authenticated using (is_admin()) with check (is_admin());
create policy "admin cliques"    on cliques    for select to authenticated using (is_admin());
create policy "admin se ve"      on admins     for select to authenticated using (user_id = auth.uid());

-- 6. Pasta das fotos (pública para leitura; só o admin envia e apaga)
-- Só imagens, até 5 MB cada (o painel já envia com bem menos que isso)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('fotos', 'fotos', true, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public = true, file_size_limit = 5242880, allowed_mime_types = array['image/jpeg','image/png','image/webp'];
create policy "admin envia fotos" on storage.objects for insert to authenticated with check (bucket_id = 'fotos' and is_admin());
create policy "admin troca fotos" on storage.objects for update to authenticated using (bucket_id = 'fotos' and is_admin());
create policy "admin apaga fotos" on storage.objects for delete to authenticated using (bucket_id = 'fotos' and is_admin());

-- 7. Categorias iniciais
insert into categorias (nome, ordem) values
  ('Sofás',1),('Conjuntos',2),('Poltronas',3),('Cabeceiras',4),('Puffs',5),('Promoções',6);
insert into categorias (nome, pai_id, ordem)
select s.nome, c.id, s.ordem from (values
  ('Sofás','Retráteis',1),('Sofás','Orgânicos',2),('Sofás','Com capitonê',3),('Sofás','Sem capitonê',4),
  ('Poltronas','Poltronas do papai',1),('Poltronas','Reclináveis',2),('Poltronas','Poltronas',3),('Poltronas','Cadeiras',4)
) as s(pai,nome,ordem) join categorias c on c.nome = s.pai and c.pai_id is null;

-- 8. DEPOIS de criar seu usuário em Authentication → Users → Add user,
--    troque o e-mail abaixo pelo seu e rode só esta linha:
-- insert into admins (user_id) select id from auth.users where email = 'SEU-EMAIL-AQUI';
