-- Tabela separada para pré-cadastro público de membros e dependentes (aguardando aprovação do secretário)

create table if not exists public.membros_pendentes (
  id bigserial primary key,
  created_at timestamptz not null default now(),
  status text not null default 'pendente' check (status in ('pendente', 'aprovado', 'rejeitado')),
  analisado_em timestamptz,
  analisado_por text,
  motivo_rejeicao text,
  membro_id bigint,

  -- Dados pessoais do titular
  nome_completo text not null,
  data_nascimento date,
  data_nascimento_raw text,
  sexo text,
  estado_civil text,
  escolaridade text,
  cpf text,
  rg text,
  telefone text,
  email text,

  -- Endereço
  endereco_rua text,
  endereco_numero text,
  endereco_bairro text,
  endereco_cidade text,
  endereco_estado text,
  endereco_cep text,

  -- Dados espirituais / eclesiásticos
  data_conversao date,
  data_conversao_raw text,
  data_batismo date,
  data_batismo_raw text,
  igreja_batismo text,
  cargo_funcao text default 'Membro',
  situacao_atual text default 'Ativo',
  tipo_membro text default 'Membro novo',
  ministerios text,

  -- Dados familiares
  nome_conjuge text,
  filhos text,
  nome_responsavel text,
  observacoes_pastorais text,
  foto_url text,

  -- Lista de dependentes enviados no mesmo formulário
  dependentes jsonb not null default '[]'::jsonb
);

create index if not exists idx_membros_pendentes_status_created
  on public.membros_pendentes (status, created_at desc);

alter table public.membros_pendentes enable row level security;

-- Qualquer pessoa com o link público pode enviar um pré-cadastro (sempre como 'pendente')
drop policy if exists membros_pendentes_public_insert on public.membros_pendentes;
create policy membros_pendentes_public_insert on public.membros_pendentes
  for insert to public
  with check (status = 'pendente');

-- Leitura/atualização/exclusão para o app da secretaria (usa chave anon no client)
drop policy if exists membros_pendentes_public_select on public.membros_pendentes;
create policy membros_pendentes_public_select on public.membros_pendentes
  for select to public
  using (true);

drop policy if exists membros_pendentes_public_update on public.membros_pendentes;
create policy membros_pendentes_public_update on public.membros_pendentes
  for update to public
  using (true)
  with check (true);

drop policy if exists membros_pendentes_public_delete on public.membros_pendentes;
create policy membros_pendentes_public_delete on public.membros_pendentes
  for delete to public
  using (true);
