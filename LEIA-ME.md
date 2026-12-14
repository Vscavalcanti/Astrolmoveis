# Site Astrol Móveis

Arquivos:
- `index.html`: o site
- `painel.html`: o seu painel para cadastrar fotos
- `config.js`: onde ficam a Project URL e a chave pública do Supabase
- `schema.sql`: cria as tabelas, as regras de acesso e a pasta de fotos
- `data/trabalhos.json`: as fotos atuais, usadas enquanto o banco estiver vazio ou fora do ar

## 1. Supabase (uma vez só)
1. Crie o projeto (região São Paulo).
2. Em **SQL Editor → New query**, cole todo o `schema.sql` e clique em **Run**.
3. Em **Authentication → Users → Add user**, crie o seu usuário com e-mail e uma senha forte.
4. No SQL Editor, rode a última linha do `schema.sql` com o seu e-mail. É ela que torna você admin.
5. Em **Authentication → Sign In / Providers**, **desligue "Allow new users to sign up"**. Assim só você entra.
6. Em **Project Settings → API**, copie a **Project URL** e a chave **anon public** para o `config.js`.
   Nunca coloque a chave `service_role` / `secret` em nenhum arquivo do site.

## 2. Colocar no ar
- **Netlify** ou **Cloudflare Pages**: arraste a pasta inteira. O arquivo `_headers` já liga os cabeçalhos de segurança.
- **GitHub Pages**:
  1. Crie um repositório **público** chamado `astrol-moveis` (sem README).
  2. **Add file → Upload files**: arraste todo o conteúdo desta pasta (não a pasta em si) e clique em **Commit changes**.
  3. **Settings → Pages → Branch: main / (root) → Save**.
  4. Em 1 ou 2 minutos o site abre em `https://SEU-USUARIO.github.io/astrol-moveis/` e o painel em `.../astrol-moveis/painel.html`.
  O GitHub Pages ignora o `_headers`, mas as páginas já têm a política de segurança (CSP) por meta tag.
  Enquanto o Supabase não estiver configurado, o site mostra as fotos da pasta `img/` e o painel mostra "Falta configurar".

## 3. Primeiro acesso ao painel
Abra `seusite/painel.html`, entre com o seu login, vá em **Trabalhos → Importar trabalhos do site**.
Os 31 trabalhos atuais passam para o banco. A partir daí é só usar **Novo trabalho**.

Tipos de foto:
- **Antes + Depois** no mesmo trabalho: aparece em "Antes e depois".
- **Fechado + Aberto**: aparece em "Abre e fecha".
- **Normal**: só na galeria. A primeira foto é a capa.

## Segurança (resumo)
- O site é estático: não existe servidor próprio que um GET possa usar para enviar ou alterar algo. Toda escrita vai direto ao Supabase por POST/PATCH/DELETE com o token do seu login, e as regras (RLS) no banco só deixam o admin escrever.
- Visitantes só leem trabalhos publicados e registram cliques. Não conseguem ler os cliques, listar a pasta de fotos nem enviar arquivos.
- A pasta de fotos aceita só imagens até 5 MB, e só do admin.
- O painel diminui as fotos e apaga o GPS/EXIF antes de enviar.
- Todo texto vindo do banco é escapado antes de ir para a página (contra XSS).
- A biblioteca do Supabase está dentro da pasta `vendor/`, sem depender de CDN.
- O painel não aparece no Google (`noindex` + `robots.txt`).
