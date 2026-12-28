import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_masked_text2/flutter_masked_text2.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:admg_app/utils/image_uploader.dart';

class _DependenteDraft {
  final TextEditingController nomeController = TextEditingController();
  final MaskedTextController dataNascimentoController =
      MaskedTextController(mask: '00/00/0000');
  final MaskedTextController telefoneController =
      MaskedTextController(mask: '(00) 00000-0000');
  final MaskedTextController dataBatismoController =
      MaskedTextController(mask: '00/00/0000');
  final TextEditingController igrejaBatismoController = TextEditingController();

  String parentesco = 'Filho(a)';
  String sexo = 'Masculino';
  bool batizado = false;

  void dispose() {
    nomeController.dispose();
    dataNascimentoController.dispose();
    telefoneController.dispose();
    dataBatismoController.dispose();
    igrejaBatismoController.dispose();
  }
}

class AutoCadastroMembroPage extends StatefulWidget {
  const AutoCadastroMembroPage({super.key, this.onVoltarInicio});

  final VoidCallback? onVoltarInicio;

  @override
  State<AutoCadastroMembroPage> createState() => _AutoCadastroMembroPageState();
}

class _AutoCadastroMembroPageState extends State<AutoCadastroMembroPage> {
  final _formKey = GlobalKey<FormState>();
  final _supabase = Supabase.instance.client;
  final _uploader = ImageUploader();

  // Controladores do titular
  final _nomeController = TextEditingController();
  final _dataNascimentoController = MaskedTextController(mask: '00/00/0000');
  final _cpfController = MaskedTextController(mask: '000.000.000-00');
  final _rgController = TextEditingController();
  final _telefoneController = MaskedTextController(mask: '(00) 00000-0000');
  final _emailController = TextEditingController();
  final _enderecoRuaController = TextEditingController();
  final _enderecoNumeroController = TextEditingController();
  final _enderecoBairroController = TextEditingController();
  final _enderecoCidadeController = TextEditingController();
  final _enderecoCepController = MaskedTextController(mask: '00000-000');
  final _dataConversaoController = MaskedTextController(mask: '00/00/0000');
  final _dataBatismoController = MaskedTextController(mask: '00/00/0000');
  final _igrejaBatismoController = TextEditingController();
  final _ministeriosController = TextEditingController();
  final _nomeConjugeController = TextEditingController();
  final _nomeResponsavelController = TextEditingController();

  String _sexo = 'Masculino';
  String _estadoCivil = 'Solteiro';
  String _escolaridade = 'Ensino Médio';
  String _enderecoEstado = 'GO';
  String _tipoMembro = 'Novo convertido';

  XFile? _fotoSelecionada;
  Uint8List? _fotoBytes;
  final List<_DependenteDraft> _dependentes = [];

  bool _enviando = false;
  int? _protocoloId;

  static const _ufs = [
    'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO',
    'MA', 'MT', 'MS', 'MG', 'PA', 'PB', 'PR', 'PE', 'PI',
    'RJ', 'RN', 'RS', 'RO', 'RR', 'SC', 'SP', 'SE', 'TO',
  ];

  @override
  void dispose() {
    _nomeController.dispose();
    _dataNascimentoController.dispose();
    _cpfController.dispose();
    _rgController.dispose();
    _telefoneController.dispose();
    _emailController.dispose();
    _enderecoRuaController.dispose();
    _enderecoNumeroController.dispose();
    _enderecoBairroController.dispose();
    _enderecoCidadeController.dispose();
    _enderecoCepController.dispose();
    _dataConversaoController.dispose();
    _dataBatismoController.dispose();
    _igrejaBatismoController.dispose();
    _ministeriosController.dispose();
    _nomeConjugeController.dispose();
    _nomeResponsavelController.dispose();
    for (final d in _dependentes) {
      d.dispose();
    }
    super.dispose();
  }

  String? _parseDateToIso(String? input) {
    if (input == null) return null;
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    try {
      final dt = DateFormat('dd/MM/yyyy').parseStrict(trimmed);
      if (dt.year < 1900 || dt.year > DateTime.now().year + 1) return null;
      return DateFormat('yyyy-MM-dd').format(dt);
    } catch (_) {
      return null;
    }
  }

  void _mostrarAjuda(String titulo, String mensagem) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.info_outline, color: Color(0xFF42A5F5), size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                titulo,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Text(
          mensagem,
          style: const TextStyle(fontSize: 16, height: 1.45),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Entendi'),
          ),
        ],
      ),
    );
  }

  Widget _campoComAjuda({
    required Widget child,
    required String tituloAjuda,
    required String textoAjuda,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: child),
        const SizedBox(width: 4),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: IconButton(
            icon: const Icon(Icons.help_outline, color: Color(0xFF42A5F5)),
            tooltip: 'Ajuda sobre $tituloAjuda',
            onPressed: () => _mostrarAjuda(tituloAjuda, textoAjuda),
          ),
        ),
      ],
    );
  }

  Future<void> _selecionarFoto({required bool daCamera}) async {
    try {
      final file = daCamera
          ? await _uploader.captureFromCamera()
          : await _uploader.pickFromGallery();
      if (file == null) return;
      final bytes = await file.readAsBytes();
      setState(() {
        _fotoSelecionada = file;
        _fotoBytes = bytes;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível carregar a foto: $e')),
        );
      }
    }
  }

  Future<void> _enviarCadastro() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Confira os campos obrigatórios destacados.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _enviando = true);

    try {
      String? fotoUrl;
      if (_fotoSelecionada != null) {
        try {
          fotoUrl = await _uploader.uploadForMember(
            file: _fotoSelecionada!,
            memberId: 'pendente_${DateTime.now().millisecondsSinceEpoch}',
          );
        } catch (_) {
          // Não bloqueia o envio caso o storage falhe
        }
      }

      final dependentesPayload = _dependentes
          .where((d) => d.nomeController.text.trim().isNotEmpty)
          .map((d) => {
                'nome_completo': d.nomeController.text.trim(),
                'parentesco': d.parentesco,
                'sexo': d.sexo,
                'data_nascimento_raw':
                    d.dataNascimentoController.text.trim().isNotEmpty
                        ? d.dataNascimentoController.text.trim()
                        : null,
                'data_nascimento':
                    _parseDateToIso(d.dataNascimentoController.text),
                'telefone': d.telefoneController.text.trim().isNotEmpty
                    ? d.telefoneController.text.trim()
                    : null,
                'batizado': d.batizado,
                'data_batismo_raw':
                    d.batizado && d.dataBatismoController.text.trim().isNotEmpty
                        ? d.dataBatismoController.text.trim()
                        : null,
                'data_batismo': d.batizado
                    ? _parseDateToIso(d.dataBatismoController.text)
                    : null,
                'igreja_batismo': d.batizado &&
                        d.igrejaBatismoController.text.trim().isNotEmpty
                    ? d.igrejaBatismoController.text.trim()
                    : null,
              })
          .toList();

      final filhosResumo = dependentesPayload
          .where((d) => d['parentesco'] == 'Filho(a)')
          .map((d) => d['data_nascimento_raw'] != null
              ? '${d['nome_completo']} (${d['data_nascimento_raw']})'
              : d['nome_completo'].toString())
          .join(', ');

      final payload = {
        'status': 'pendente',
        'nome_completo': _nomeController.text.trim(),
        'sexo': _sexo,
        'estado_civil': _estadoCivil,
        'escolaridade': _escolaridade,
        'data_nascimento': _parseDateToIso(_dataNascimentoController.text),
        'data_nascimento_raw': _dataNascimentoController.text.trim().isNotEmpty
            ? _dataNascimentoController.text.trim()
            : null,
        'cpf': _cpfController.text.trim().isNotEmpty
            ? _cpfController.text.trim()
            : null,
        'rg': _rgController.text.trim().isNotEmpty
            ? _rgController.text.trim()
            : null,
        'telefone': _telefoneController.text.trim().isNotEmpty
            ? _telefoneController.text.trim()
            : null,
        'email': _emailController.text.trim().isNotEmpty
            ? _emailController.text.trim()
            : null,
        'endereco_rua': _enderecoRuaController.text.trim().isNotEmpty
            ? _enderecoRuaController.text.trim()
            : null,
        'endereco_numero': _enderecoNumeroController.text.trim().isNotEmpty
            ? _enderecoNumeroController.text.trim()
            : null,
        'endereco_bairro': _enderecoBairroController.text.trim().isNotEmpty
            ? _enderecoBairroController.text.trim()
            : null,
        'endereco_cidade': _enderecoCidadeController.text.trim().isNotEmpty
            ? _enderecoCidadeController.text.trim()
            : null,
        'endereco_estado': _enderecoEstado,
        'endereco_cep': _enderecoCepController.text.trim().isNotEmpty
            ? _enderecoCepController.text.trim()
            : null,
        'data_conversao': _parseDateToIso(_dataConversaoController.text),
        'data_conversao_raw': _dataConversaoController.text.trim().isNotEmpty
            ? _dataConversaoController.text.trim()
            : null,
        'data_batismo': _parseDateToIso(_dataBatismoController.text),
        'data_batismo_raw': _dataBatismoController.text.trim().isNotEmpty
            ? _dataBatismoController.text.trim()
            : null,
        'igreja_batismo': _igrejaBatismoController.text.trim().isNotEmpty
            ? _igrejaBatismoController.text.trim()
            : null,
        'tipo_membro': _tipoMembro,
        'ministerios': _ministeriosController.text.trim().isNotEmpty
            ? _ministeriosController.text.trim()
            : null,
        'nome_conjuge': _nomeConjugeController.text.trim().isNotEmpty
            ? _nomeConjugeController.text.trim()
            : null,
        'filhos': filhosResumo.isNotEmpty ? filhosResumo : null,
        'nome_responsavel': _nomeResponsavelController.text.trim().isNotEmpty
            ? _nomeResponsavelController.text.trim()
            : null,
        'foto_url': fotoUrl,
        'dependentes': dependentesPayload,
      };

      final res = await _supabase
          .from('membros_pendentes')
          .insert(payload)
          .select('id')
          .single();

      if (mounted) {
        setState(() {
          _enviando = false;
          _protocoloId = res['id'] as int?;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _enviando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao enviar cadastro: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _limparParaNovo() {
    _nomeController.clear();
    _dataNascimentoController.clear();
    _cpfController.clear();
    _rgController.clear();
    _telefoneController.clear();
    _emailController.clear();
    _enderecoRuaController.clear();
    _enderecoNumeroController.clear();
    _enderecoBairroController.clear();
    _enderecoCidadeController.clear();
    _enderecoCepController.clear();
    _dataConversaoController.clear();
    _dataBatismoController.clear();
    _igrejaBatismoController.clear();
    _ministeriosController.clear();
    _nomeConjugeController.clear();
    _nomeResponsavelController.clear();
    for (final d in _dependentes) {
      d.dispose();
    }
    setState(() {
      _dependentes.clear();
      _fotoSelecionada = null;
      _fotoBytes = null;
      _protocoloId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Auto-Cadastro de Membro'),
        centerTitle: true,
        leading: widget.onVoltarInicio != null
            ? IconButton(
                icon: const Icon(Icons.home),
                tooltip: 'Ir para o início',
                onPressed: widget.onVoltarInicio,
              )
            : null,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE3F2FD), Color(0xFFBBDEFB)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: _protocoloId != null
                  ? _buildTelaSucesso()
                  : _buildFormulario(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTelaSucesso() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 42,
                backgroundColor: Color(0xFFE8F5E9),
                child: Icon(Icons.check_circle, color: Colors.green, size: 56),
              ),
              const SizedBox(height: 20),
              const Text(
                'Pré-Cadastro Enviado!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F2FD),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Protocolo #$_protocoloId',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1976D2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Suas informações (e de seus dependentes, se adicionados) foram recebidas com sucesso e agora aguardam a conferência da secretaria da igreja.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.black54, height: 1.5),
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: _limparParaNovo,
                    icon: const Icon(Icons.person_add),
                    label: const Text('Fazer outro cadastro'),
                  ),
                  if (widget.onVoltarInicio != null)
                    OutlinedButton.icon(
                      onPressed: widget.onVoltarInicio,
                      icon: const Icon(Icons.home),
                      label: const Text('Voltar ao início'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormulario() {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cabeçalho institucional
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Image.asset(
                      'assets/assets/img/logo/Logo.png',
                      height: 72,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.church,
                        size: 64,
                        color: Color(0xFF42A5F5),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Ficha de Auto-Cadastro',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Preencha seus dados e adicione seus dependentes abaixo. '
                      'Toque no ícone (?) caso tenha dúvida em algum campo.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Seção 1: Dados Pessoais e Foto
            _buildSecaoCard(
              numero: '1',
              titulo: 'Dados Pessoais',
              icone: Icons.person,
              children: [
                Center(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 44,
                        backgroundColor: const Color(0xFFE3F2FD),
                        backgroundImage:
                            _fotoBytes != null ? MemoryImage(_fotoBytes!) : null,
                        child: _fotoBytes == null
                            ? const Icon(Icons.person,
                                size: 46, color: Color(0xFF42A5F5))
                            : null,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton.icon(
                            onPressed: () => _selecionarFoto(daCamera: false),
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Escolher Foto'),
                          ),
                          TextButton.icon(
                            onPressed: () => _selecionarFoto(daCamera: true),
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Tirar Foto'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nomeController,
                  decoration: const InputDecoration(
                    labelText: 'Nome Completo *',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Informe seu nome completo'
                      : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _dataNascimentoController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Data de Nascimento',
                          hintText: 'DD/MM/AAAA',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _sexo,
                        decoration: const InputDecoration(labelText: 'Sexo'),
                        items: const [
                          DropdownMenuItem(
                              value: 'Masculino', child: Text('Masculino')),
                          DropdownMenuItem(
                              value: 'Feminino', child: Text('Feminino')),
                        ],
                        onChanged: (v) => setState(() => _sexo = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _estadoCivil,
                  decoration: const InputDecoration(labelText: 'Estado Civil'),
                  items: const [
                    DropdownMenuItem(value: 'Solteiro', child: Text('Solteiro')),
                    DropdownMenuItem(value: 'Casado', child: Text('Casado')),
                    DropdownMenuItem(
                        value: 'Divorciado', child: Text('Divorciado')),
                    DropdownMenuItem(value: 'Viúvo', child: Text('Viúvo')),
                    DropdownMenuItem(value: 'Outros', child: Text('Outros')),
                  ],
                  onChanged: (v) => setState(() => _estadoCivil = v!),
                ),
                const SizedBox(height: 12),
                _campoComAjuda(
                  tituloAjuda: 'Escolaridade',
                  textoAjuda:
                      'Selecione o nível de estudo mais alto que você já concluiu (ou está cursando atualmente).',
                  child: DropdownButtonFormField<String>(
                    value: _escolaridade,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Escolaridade'),
                    items: const [
                      DropdownMenuItem(
                          value: 'Analfabeto', child: Text('Analfabeto')),
                      DropdownMenuItem(
                          value: 'Ensino Fundamental Incompleto',
                          child: Text('Ensino Fundamental Incompleto')),
                      DropdownMenuItem(
                          value: 'Ensino Fundamental',
                          child: Text('Ensino Fundamental')),
                      DropdownMenuItem(
                          value: 'Ensino Médio Incompleto',
                          child: Text('Ensino Médio Incompleto')),
                      DropdownMenuItem(
                          value: 'Ensino Médio', child: Text('Ensino Médio')),
                      DropdownMenuItem(
                          value: 'Ensino Superior Incompleto',
                          child: Text('Ensino Superior Incompleto')),
                      DropdownMenuItem(
                          value: 'Ensino Superior',
                          child: Text('Ensino Superior')),
                      DropdownMenuItem(
                          value: 'Pós-graduação', child: Text('Pós-graduação')),
                      DropdownMenuItem(
                          value: 'Mestrado', child: Text('Mestrado')),
                      DropdownMenuItem(
                          value: 'Doutorado', child: Text('Doutorado')),
                    ],
                    onChanged: (v) => setState(() => _escolaridade = v!),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _cpfController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'CPF',
                          hintText: '000.000.000-00',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _rgController,
                        decoration: const InputDecoration(labelText: 'RG'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _campoComAjuda(
                  tituloAjuda: 'Nome do Responsável',
                  textoAjuda:
                      'Preencha apenas se este cadastro for de um menor de 18 anos. Informe o nome completo do pai, mãe ou responsável legal.',
                  child: TextFormField(
                    controller: _nomeResponsavelController,
                    decoration: const InputDecoration(
                      labelText: 'Nome do Responsável (se menor)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Seção 2: Contato e Endereço
            _buildSecaoCard(
              numero: '2',
              titulo: 'Contato e Endereço',
              icone: Icons.location_on,
              children: [
                TextFormField(
                  controller: _telefoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Telefone / WhatsApp *',
                    hintText: '(00) 00000-0000',
                    prefixIcon: Icon(Icons.phone),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Informe um telefone para contato'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'E-mail',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _enderecoRuaController,
                        decoration: const InputDecoration(labelText: 'Rua / Av.'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: TextFormField(
                        controller: _enderecoNumeroController,
                        decoration: const InputDecoration(labelText: 'Nº'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _enderecoBairroController,
                        decoration: const InputDecoration(labelText: 'Bairro'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _enderecoCidadeController,
                        decoration: const InputDecoration(labelText: 'Cidade'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _enderecoEstado,
                        decoration: const InputDecoration(labelText: 'Estado'),
                        items: _ufs
                            .map((uf) =>
                                DropdownMenuItem(value: uf, child: Text(uf)))
                            .toList(),
                        onChanged: (v) => setState(() => _enderecoEstado = v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _enderecoCepController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'CEP',
                          hintText: '00000-000',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Seção 3: Dados Espirituais
            _buildSecaoCard(
              numero: '3',
              titulo: 'Vida Cristã',
              icone: Icons.auto_stories,
              children: [
                _campoComAjuda(
                  tituloAjuda: 'Tipo de Membro',
                  textoAjuda:
                      '• Novo convertido: aceitou a Jesus recentemente.\n'
                      '• Transferido: veio de outra igreja com carta/transferência.\n'
                      '• Membro antigo: já congrega na igreja há bastante tempo.\n'
                      '• Visitante: ainda está conhecendo a igreja.',
                  child: DropdownButtonFormField<String>(
                    value: _tipoMembro,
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
                    onChanged: (v) => setState(() => _tipoMembro = v!),
                  ),
                ),
                const SizedBox(height: 12),
                _campoComAjuda(
                  tituloAjuda: 'Data de Conversão',
                  textoAjuda:
                      'É a data aproximada em que você aceitou a Jesus. Se não lembrar o dia exato, pode deixar em branco ou colocar uma data aproximada.',
                  child: TextFormField(
                    controller: _dataConversaoController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Data de Conversão',
                      hintText: 'DD/MM/AAAA',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _campoComAjuda(
                  tituloAjuda: 'Batismo nas Águas',
                  textoAjuda:
                      'Informe a data do seu batismo nas águas e o nome da igreja onde foi batizado. Se ainda não foi batizado, deixe em branco.',
                  child: Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _dataBatismoController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Data de Batismo',
                            hintText: 'DD/MM/AAAA',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _igrejaBatismoController,
                          decoration: const InputDecoration(
                            labelText: 'Igreja do Batismo',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _campoComAjuda(
                  tituloAjuda: 'Ministérios',
                  textoAjuda:
                      'Exemplo: Louvor, Infantil, Diaconato, Recepção, Mídia, Intercessão. Pode listar mais de um separado por vírgula.',
                  child: TextFormField(
                    controller: _ministeriosController,
                    decoration: const InputDecoration(
                      labelText: 'Ministério(s) que participa',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Seção 4: Família e Dependentes
            _buildSecaoCard(
              numero: '4',
              titulo: 'Família e Dependentes',
              icone: Icons.family_restroom,
              trailing: IconButton(
                icon: const Icon(Icons.help_outline, color: Color(0xFF42A5F5)),
                tooltip: 'Como cadastrar dependentes?',
                onPressed: () => _mostrarAjuda(
                  'Família e Dependentes',
                  'Aqui você pode cadastrar seu cônjuge, filhos ou outros familiares que moram com você no mesmo endereço. '
                      'Assim a secretaria aprova toda a família de uma só vez, sem precisar preencher tudo novamente!',
                ),
              ),
              children: [
                TextFormField(
                  controller: _nomeConjugeController,
                  decoration: const InputDecoration(
                    labelText: 'Nome do Cônjuge (se casado)',
                  ),
                ),
                const SizedBox(height: 16),
                if (_dependentes.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: const Text(
                      'Nenhum dependente adicionado. Toque no botão abaixo se quiser incluir filhos, cônjuge ou familiares.',
                      style: TextStyle(fontSize: 14, color: Colors.black54),
                    ),
                  ),
                ..._dependentes.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final dep = entry.value;
                  return _buildDependenteCard(idx, dep);
                }),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _dependentes.add(_DependenteDraft());
                    });
                  },
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Adicionar Dependente'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1976D2),
                    side: const BorderSide(color: Color(0xFF42A5F5)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Botão enviar
            ElevatedButton.icon(
              onPressed: _enviando ? null : _enviarCadastro,
              icon: _enviando
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send),
              label: Text(
                _enviando ? 'Enviando...' : 'Enviar Pré-Cadastro',
                style: const TextStyle(fontSize: 18),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSecaoCard({
    required String numero,
    required String titulo,
    required IconData icone,
    required List<Widget> children,
    Widget? trailing,
  }) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: const Color(0xFF42A5F5),
                  child: Text(
                    numero,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Icon(icone, color: const Color(0xFF42A5F5)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
            const Divider(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildDependenteCard(int idx, _DependenteDraft dep) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F9FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBBDEFB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Dependente ${idx + 1}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1976D2),
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                tooltip: 'Remover dependente',
                onPressed: () {
                  setState(() {
                    dep.dispose();
                    _dependentes.removeAt(idx);
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: dep.nomeController,
            decoration: const InputDecoration(
              labelText: 'Nome Completo do Dependente *',
              fillColor: Colors.white,
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Informe o nome ou remova este dependente'
                : null,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: dep.parentesco,
                  decoration: const InputDecoration(
                    labelText: 'Parentesco',
                    fillColor: Colors.white,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Filho(a)', child: Text('Filho(a)')),
                    DropdownMenuItem(value: 'Cônjuge', child: Text('Cônjuge')),
                    DropdownMenuItem(value: 'Pai/Mãe', child: Text('Pai/Mãe')),
                    DropdownMenuItem(value: 'Neto(a)', child: Text('Neto(a)')),
                    DropdownMenuItem(value: 'Outro', child: Text('Outro')),
                  ],
                  onChanged: (v) => setState(() => dep.parentesco = v!),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: dep.sexo,
                  decoration: const InputDecoration(
                    labelText: 'Sexo',
                    fillColor: Colors.white,
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 'Masculino', child: Text('Masculino')),
                    DropdownMenuItem(value: 'Feminino', child: Text('Feminino')),
                  ],
                  onChanged: (v) => setState(() => dep.sexo = v!),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: dep.dataNascimentoController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nascimento',
                    hintText: 'DD/MM/AAAA',
                    fillColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: dep.telefoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'WhatsApp (opcional)',
                    hintText: '(00) 00000-0000',
                    fillColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Já é batizado nas águas?'),
            value: dep.batizado,
            activeColor: const Color(0xFF42A5F5),
            onChanged: (v) => setState(() => dep.batizado = v),
          ),
          if (dep.batizado) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: dep.dataBatismoController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Data do Batismo',
                      hintText: 'DD/MM/AAAA',
                      fillColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: dep.igrejaBatismoController,
                    decoration: const InputDecoration(
                      labelText: 'Igreja do Batismo',
                      fillColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
