import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AprovarCadastrosPage extends StatefulWidget {
  const AprovarCadastrosPage({super.key});

  @override
  State<AprovarCadastrosPage> createState() => _AprovarCadastrosPageState();
}

class _AprovarCadastrosPageState extends State<AprovarCadastrosPage> {
  final _supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _registros = [];
  bool _carregando = true;
  String _filtroStatus = 'pendente';
  String _termoBusca = '';
  final TextEditingController _buscaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _carregarRegistros();
  }

  @override
  void dispose() {
    _buscaController.dispose();
    super.dispose();
  }

  String _gerarLinkAutoCadastro() {
    if (kIsWeb) {
      final path = Uri.base.path;
      final cleanPath = path.endsWith('/')
          ? path
          : path.substring(0, path.lastIndexOf('/') + 1);
      return '${Uri.base.origin}$cleanPath?cadastro=membro';
    }
    return '?cadastro=membro';
  }

  Future<void> _copiarLink() async {
    final link = _gerarLinkAutoCadastro();
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          kIsWeb
              ? 'Link copiado: $link'
              : 'Adicione "?cadastro=membro" ao endereço do site: $link',
        ),
        backgroundColor: const Color(0xFF42A5F5),
      ),
    );
  }

  Future<void> _carregarRegistros() async {
    try {
      setState(() => _carregando = true);
      final response = await _supabase
          .from('membros_pendentes')
          .select('*')
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        _registros = List<Map<String, dynamic>>.from(response);
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _carregando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao carregar pré-cadastros: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  List<Map<String, dynamic>> _filtrados() {
    return _registros.where((r) {
      if ((r['status'] ?? 'pendente') != _filtroStatus) return false;
      if (_termoBusca.trim().isEmpty) return true;
      final termo = _termoBusca.toLowerCase();
      final nome = (r['nome_completo'] ?? '').toString().toLowerCase();
      final tel = (r['telefone'] ?? '').toString().toLowerCase();
      return nome.contains(termo) || tel.contains(termo);
    }).toList();
  }

  int _contarPorStatus(String status) {
    return _registros.where((r) => (r['status'] ?? 'pendente') == status).length;
  }

  String _formatarDataHora(dynamic raw) {
    if (raw == null) return '-';
    try {
      final dt = DateTime.parse(raw.toString()).toLocal();
      return DateFormat('dd/MM/yyyy HH:mm').format(dt);
    } catch (_) {
      return raw.toString();
    }
  }

  List<Map<String, dynamic>> _extrairDependentes(Map<String, dynamic> item) {
    final raw = item['dependentes'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  Future<String> _obterNomeSecretario() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('usuario_nome') ?? 'Secretaria';
  }

  void _abrirRevisao(Map<String, dynamic> item) {
    final dependentes = _extrairDependentes(item);
    final selecionarDependente =
        List<bool>.filled(dependentes.length, true);

    final nomeController =
        TextEditingController(text: item['nome_completo']?.toString() ?? '');
    final telefoneController =
        TextEditingController(text: item['telefone']?.toString() ?? '');
    final observacoesController = TextEditingController(
        text: item['observacoes_pastorais']?.toString() ?? '');

    String cargoSelecionado = item['cargo_funcao']?.toString() ?? 'Membro';
    String situacaoSelecionada = item['situacao_atual']?.toString() ?? 'Ativo';
    String tipoMembroSelecionado =
        item['tipo_membro']?.toString() ?? 'Novo convertido';
    bool processando = false;

    final statusAtual = (item['status'] ?? 'pendente').toString();

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFFE3F2FD),
                backgroundImage: item['foto_url'] != null
                    ? NetworkImage(item['foto_url'].toString())
                    : null,
                child: item['foto_url'] == null
                    ? const Icon(Icons.person, color: Color(0xFF42A5F5))
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['nome_completo']?.toString() ?? 'Pré-cadastro',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Enviado em ${_formatarDataHora(item['created_at'])}',
                      style:
                          const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 620,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _infoLinha('Nascimento', item['data_nascimento_raw']),
                  _infoLinha('Sexo', item['sexo']),
                  _infoLinha('Estado Civil', item['estado_civil']),
                  _infoLinha('Escolaridade', item['escolaridade']),
                  _infoLinha('CPF', item['cpf']),
                  _infoLinha('RG', item['rg']),
                  _infoLinha('E-mail', item['email']),
                  _infoLinha('Endereço', _formatarEndereco(item)),
                  _infoLinha('Conversão', item['data_conversao_raw']),
                  _infoLinha('Batismo', item['data_batismo_raw']),
                  _infoLinha('Igreja Batismo', item['igreja_batismo']),
                  _infoLinha('Ministérios', item['ministerios']),
                  _infoLinha('Cônjuge', item['nome_conjuge']),
                  _infoLinha('Responsável', item['nome_responsavel']),
                  const Divider(height: 24),

                  const Text(
                    'Ajustes da Secretaria',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1976D2),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nomeController,
                    enabled: statusAtual == 'pendente',
                    decoration: const InputDecoration(labelText: 'Nome Completo'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: telefoneController,
                    enabled: statusAtual == 'pendente',
                    decoration:
                        const InputDecoration(labelText: 'Telefone / WhatsApp'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: cargoSelecionado,
                          decoration:
                              const InputDecoration(labelText: 'Cargo/Função'),
                          items: const [
                            DropdownMenuItem(
                                value: 'Membro', child: Text('Membro')),
                            DropdownMenuItem(
                                value: 'Diácono', child: Text('Diácono')),
                            DropdownMenuItem(
                                value: 'Presbítero', child: Text('Presbítero')),
                            DropdownMenuItem(
                                value: 'Pastor', child: Text('Pastor')),
                            DropdownMenuItem(
                                value: 'Missionário(a)',
                                child: Text('Missionário(a)')),
                            DropdownMenuItem(
                                value: 'Evangelista',
                                child: Text('Evangelista')),
                            DropdownMenuItem(
                                value: 'Outros', child: Text('Outros')),
                          ],
                          onChanged: statusAtual == 'pendente'
                              ? (v) =>
                                  setDialogState(() => cargoSelecionado = v!)
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: situacaoSelecionada,
                          decoration:
                              const InputDecoration(labelText: 'Situação'),
                          items: const [
                            DropdownMenuItem(
                                value: 'Ativo', child: Text('Ativo')),
                            DropdownMenuItem(
                                value: 'Afastado', child: Text('Afastado')),
                            DropdownMenuItem(
                                value: 'Transferido',
                                child: Text('Transferido')),
                            DropdownMenuItem(
                                value: 'Falecido', child: Text('Falecido')),
                            DropdownMenuItem(
                                value: 'Outros', child: Text('Outros')),
                          ],
                          onChanged: statusAtual == 'pendente'
                              ? (v) => setDialogState(
                                  () => situacaoSelecionada = v!)
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: tipoMembroSelecionado,
                    decoration:
                        const InputDecoration(labelText: 'Tipo de Membro'),
                    items: const [
                      DropdownMenuItem(
                          value: 'Novo convertido',
                          child: Text('Novo convertido')),
                      DropdownMenuItem(
                          value: 'Transferido', child: Text('Transferido')),
                      DropdownMenuItem(
                          value: 'Membro antigo', child: Text('Membro antigo')),
                      DropdownMenuItem(
                          value: 'Visitante', child: Text('Visitante')),
                      DropdownMenuItem(value: 'Outros', child: Text('Outros')),
                    ],
                    onChanged: statusAtual == 'pendente'
                        ? (v) =>
                            setDialogState(() => tipoMembroSelecionado = v!)
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: observacoesController,
                    maxLines: 2,
                    enabled: statusAtual == 'pendente',
                    decoration: const InputDecoration(
                      labelText: 'Observações Pastorais',
                    ),
                  ),

                  if (dependentes.isNotEmpty) ...[
                    const Divider(height: 28),
                    Text(
                      'Dependentes Informados (${dependentes.length})',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1976D2),
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (statusAtual == 'pendente')
                      const Text(
                        'Marque os dependentes que também devem ser cadastrados como membros individuais:',
                        style: TextStyle(fontSize: 13, color: Colors.black54),
                      ),
                    const SizedBox(height: 8),
                    ...dependentes.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final dep = entry.value;
                      final detalhes = [
                        dep['parentesco'],
                        dep['sexo'],
                        if (dep['data_nascimento_raw'] != null)
                          'Nasc: ${dep['data_nascimento_raw']}',
                        if (dep['batizado'] == true) 'Batizado(a)',
                      ].where((e) => e != null).join(' • ');

                      return Card(
                        color: const Color(0xFFF5F9FF),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: const BorderSide(color: Color(0xFFBBDEFB)),
                        ),
                        child: CheckboxListTile(
                          value: statusAtual == 'pendente'
                              ? selecionarDependente[idx]
                              : true,
                          onChanged: statusAtual == 'pendente'
                              ? (v) => setDialogState(
                                  () => selecionarDependente[idx] = v ?? false)
                              : null,
                          activeColor: const Color(0xFF42A5F5),
                          title: Text(
                            dep['nome_completo']?.toString() ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(detalhes),
                        ),
                      );
                    }),
                  ],

                  if (statusAtual == 'rejeitado' &&
                      item['motivo_rejeicao'] != null) ...[
                    const Divider(height: 24),
                    Text(
                      'Motivo da rejeição: ${item['motivo_rejeicao']}',
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: processando ? null : () => Navigator.pop(dialogCtx),
              child: const Text('Fechar'),
            ),
            if (statusAtual == 'pendente') ...[
              TextButton(
                onPressed: processando
                    ? null
                    : () async {
                        final motivo = await _pedirMotivoRejeicao();
                        if (motivo == null) return;
                        setDialogState(() => processando = true);
                        await _rejeitarRegistro(item['id'], motivo);
                        if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                      },
                child: const Text(
                  'Rejeitar',
                  style: TextStyle(color: Colors.red),
                ),
              ),
              ElevatedButton.icon(
                onPressed: processando
                    ? null
                    : () async {
                        if (nomeController.text.trim().isEmpty) return;
                        setDialogState(() => processando = true);
                        await _aprovarRegistro(
                          item: item,
                          nomeEditado: nomeController.text.trim(),
                          telefoneEditado: telefoneController.text.trim(),
                          cargo: cargoSelecionado,
                          situacao: situacaoSelecionada,
                          tipoMembro: tipoMembroSelecionado,
                          observacoes: observacoesController.text.trim(),
                          dependentes: dependentes,
                          incluirDependentes: selecionarDependente,
                        );
                        if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                      },
                icon: processando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check),
                label: const Text('Aprovar e Cadastrar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<String?> _pedirMotivoRejeicao() async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rejeitar Pré-Cadastro'),
        content: TextField(
          controller: controller,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Motivo (opcional)',
            hintText: 'Ex.: Cadastro duplicado',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Confirmar Rejeição'),
          ),
        ],
      ),
    );
  }

  Future<void> _rejeitarRegistro(dynamic id, String motivo) async {
    try {
      final secretario = await _obterNomeSecretario();
      await _supabase.from('membros_pendentes').update({
        'status': 'rejeitado',
        'analisado_em': DateTime.now().toUtc().toIso8601String(),
        'analisado_por': secretario,
        'motivo_rejeicao': motivo.isNotEmpty ? motivo : null,
      }).eq('id', id);

      await _carregarRegistros();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pré-cadastro marcado como rejeitado.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao rejeitar: $e')),
        );
      }
    }
  }

  Future<void> _aprovarRegistro({
    required Map<String, dynamic> item,
    required String nomeEditado,
    required String telefoneEditado,
    required String cargo,
    required String situacao,
    required String tipoMembro,
    required String observacoes,
    required List<Map<String, dynamic>> dependentes,
    required List<bool> incluirDependentes,
  }) async {
    try {
      final secretario = await _obterNomeSecretario();

      final dadosTitular = {
        'nome_completo': nomeEditado,
        'sexo': item['sexo'],
        'estado_civil': item['estado_civil'],
        'escolaridade': item['escolaridade'],
        'cargo_funcao': cargo,
        'situacao_atual': situacao,
        'tipo_membro': tipoMembro,
        'data_nascimento': item['data_nascimento'],
        'data_nascimento_raw': item['data_nascimento_raw'],
        'cpf': item['cpf'],
        'rg': item['rg'],
        'telefone': telefoneEditado.isNotEmpty ? telefoneEditado : null,
        'email': item['email'],
        'endereco_rua': item['endereco_rua'],
        'endereco_numero': item['endereco_numero'],
        'endereco_bairro': item['endereco_bairro'],
        'endereco_cidade': item['endereco_cidade'],
        'endereco_estado': item['endereco_estado'],
        'endereco_cep': item['endereco_cep'],
        'data_conversao': item['data_conversao'],
        'data_conversao_raw': item['data_conversao_raw'],
        'data_batismo': item['data_batismo'],
        'data_batismo_raw': item['data_batismo_raw'],
        'igreja_batismo': item['igreja_batismo'],
        'ministerios': item['ministerios'],
        'nome_conjuge': item['nome_conjuge'],
        'filhos': item['filhos'],
        'nome_responsavel': item['nome_responsavel'],
        'observacoes_pastorais':
            observacoes.isNotEmpty ? observacoes : null,
        'foto_url': item['foto_url'],
      };

      final titularInserido = await _supabase
          .from('membros')
          .insert(dadosTitular)
          .select('id')
          .single();

      int dependentesCadastrados = 0;
      for (int i = 0; i < dependentes.length; i++) {
        if (!incluirDependentes[i]) continue;
        final dep = dependentes[i];
        final parentesco = dep['parentesco']?.toString() ?? 'Outro';

        final dadosDep = {
          'nome_completo': dep['nome_completo'],
          'sexo': dep['sexo'],
          'estado_civil': parentesco == 'Cônjuge' ? 'Casado' : 'Solteiro',
          'cargo_funcao': 'Membro',
          'situacao_atual': 'Ativo',
          'tipo_membro': tipoMembro,
          'data_nascimento': dep['data_nascimento'],
          'data_nascimento_raw': dep['data_nascimento_raw'],
          'telefone': dep['telefone'] ??
              (telefoneEditado.isNotEmpty ? telefoneEditado : null),
          'endereco_rua': item['endereco_rua'],
          'endereco_numero': item['endereco_numero'],
          'endereco_bairro': item['endereco_bairro'],
          'endereco_cidade': item['endereco_cidade'],
          'endereco_estado': item['endereco_estado'],
          'endereco_cep': item['endereco_cep'],
          'data_batismo': dep['data_batismo'],
          'data_batismo_raw': dep['data_batismo_raw'],
          'igreja_batismo': dep['igreja_batismo'],
          'nome_conjuge': parentesco == 'Cônjuge' ? nomeEditado : null,
          'nome_responsavel': parentesco == 'Filho(a)' ? nomeEditado : null,
          'observacoes_pastorais':
              'Cadastrado como dependente ($parentesco) de $nomeEditado.',
        };

        await _supabase.from('membros').insert(dadosDep);
        dependentesCadastrados++;
      }

      await _supabase.from('membros_pendentes').update({
        'status': 'aprovado',
        'analisado_em': DateTime.now().toUtc().toIso8601String(),
        'analisado_por': secretario,
        'membro_id': titularInserido['id'],
      }).eq('id', item['id']);

      await _carregarRegistros();
      if (mounted) {
        final msg = dependentesCadastrados > 0
            ? 'Aprovado! Titular + $dependentesCadastrados dependente(s) cadastrados.'
            : 'Membro aprovado e cadastrado com sucesso!';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao aprovar cadastro: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _formatarEndereco(Map<String, dynamic> item) {
    final partes = [
      item['endereco_rua'],
      item['endereco_numero'] != null ? 'nº ${item['endereco_numero']}' : null,
      item['endereco_bairro'],
      item['endereco_cidade'],
      item['endereco_estado'],
      item['endereco_cep'],
    ].where((e) => e != null && e.toString().trim().isNotEmpty).toList();
    return partes.isEmpty ? '-' : partes.join(', ');
  }

  Widget _infoLinha(String label, dynamic valor) {
    final texto = (valor == null || valor.toString().trim().isEmpty)
        ? '-'
        : valor.toString();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.black54,
              ),
            ),
          ),
          Expanded(child: Text(texto)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lista = _filtrados();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Aprovar Pré-Cadastros'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.link),
            tooltip: 'Copiar Link de Auto-Cadastro',
            onPressed: _copiarLink,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Atualizar',
            onPressed: _carregarRegistros,
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE3F2FD), Color(0xFFBBDEFB)],
          ),
        ),
        child: Column(
          children: [
            // Barra de filtros e link rápido
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _buscaController,
                          decoration: const InputDecoration(
                            hintText: 'Buscar por nome ou telefone...',
                            prefixIcon: Icon(Icons.search),
                            isDense: true,
                          ),
                          onChanged: (v) => setState(() => _termoBusca = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _copiarLink,
                        icon: const Icon(Icons.share, size: 18),
                        label: const Text('Copiar Link'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildChipFiltro(
                          'pendente',
                          'Pendentes (${_contarPorStatus('pendente')})',
                          Colors.orange,
                        ),
                        const SizedBox(width: 8),
                        _buildChipFiltro(
                          'aprovado',
                          'Aprovados (${_contarPorStatus('aprovado')})',
                          Colors.green,
                        ),
                        const SizedBox(width: 8),
                        _buildChipFiltro(
                          'rejeitado',
                          'Rejeitados (${_contarPorStatus('rejeitado')})',
                          Colors.red,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Lista
            Expanded(
              child: _carregando
                  ? const Center(child: CircularProgressIndicator())
                  : lista.isEmpty
                      ? Center(
                          child: Card(
                            margin: const EdgeInsets.all(24),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.inbox_outlined,
                                      size: 56, color: Color(0xFF42A5F5)),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Nenhum cadastro $_filtroStatus encontrado.',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Use "Copiar Link" acima para enviar o formulário de auto-cadastro aos membros.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.black54),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _carregarRegistros,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: lista.length,
                            itemBuilder: (ctx, i) {
                              final item = lista[i];
                              final deps = _extrairDependentes(item);
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                  leading: CircleAvatar(
                                    radius: 26,
                                    backgroundColor: const Color(0xFFE3F2FD),
                                    backgroundImage: item['foto_url'] != null
                                        ? NetworkImage(
                                            item['foto_url'].toString())
                                        : null,
                                    child: item['foto_url'] == null
                                        ? const Icon(Icons.person,
                                            color: Color(0xFF42A5F5))
                                        : null,
                                  ),
                                  title: Text(
                                    item['nome_completo']?.toString() ?? '',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 17,
                                    ),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 4),
                                      Text(
                                        '${item['telefone'] ?? 'Sem telefone'} • ${item['tipo_membro'] ?? ''}',
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Enviado em ${_formatarDataHora(item['created_at'])}',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.black54),
                                      ),
                                      if (deps.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE3F2FD),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            '+ ${deps.length} dependente(s)',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF1976D2),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  trailing: const Icon(
                                    Icons.arrow_forward_ios,
                                    color: Color(0xFF42A5F5),
                                  ),
                                  onTap: () => _abrirRevisao(item),
                                ),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChipFiltro(String valor, String label, Color cor) {
    final selecionado = _filtroStatus == valor;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: selecionado ? Colors.white : Colors.black87,
          fontWeight: FontWeight.bold,
        ),
      ),
      selected: selecionado,
      selectedColor: cor,
      backgroundColor: const Color(0xFFF5F5F5),
      onSelected: (_) => setState(() => _filtroStatus = valor),
    );
  }
}
