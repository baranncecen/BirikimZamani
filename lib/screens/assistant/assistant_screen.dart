import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/finance_provider.dart';
import '../../services/ai_assistant_service.dart';
import '../../theme/app_theme.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final AiAssistantService _service = AiAssistantService();
  final TextEditingController _questionCtrl = TextEditingController();
  final List<Map<String, String>> _messages = [];
  bool _loading = false;

  final List<String> _presetQuestions = const [
    'Bu ay ne kadar harcadım?',
    'En çok param nereye gitmiş?',
    'Maaşıma kadar ne kadar harcayabilirim?',
    'Bütün borçlarımı ödersem ne kadar param kalır?',
    'Bu ay ne kadar biriktirebilirim?',
    'Geçen aya göre daha fazla mı harcadım?',
    'Gereksiz harcamalarım neler?',
    'Ay sonuna kadar bütçemi nasıl yönetmeliyim?',
  ];

  Future<void> _send(String q) async {
    if (q.trim().isEmpty) return;
    final provider = context.read<FinanceProvider>();
    setState(() {
      _messages.add({'role': 'user', 'text': q.trim()});
      _loading = true;
      _questionCtrl.clear();
    });

    final reply = await _service.askQuestion(
      question: q,
      summary: provider.summary,
      simulation: provider.simulation,
      transactions: provider.transactions,
      categories: provider.categories,
      debts: provider.debts,
      goals: provider.goals,
      currencySymbol: provider.settings.currencySymbol,
      now: DateTime.now(),
    );

    if (mounted) {
      setState(() {
        _messages.add({'role': 'assistant', 'text': reply});
        _loading = false;
      });
    }
  }

  Future<void> _configureApiKey() async {
    final existing = await _service.getApiKey() ?? '';
    final ctrl = TextEditingController(text: existing);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Güvenli Yapay Zekâ API Anahtarı'),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Gemini API Anahtarı (İsteğe Bağlı)',
            helperText: 'Boş bırakılırsa yerel çevrimdışı analiz motoru kullanılır.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () async {
              await _service.saveApiKey(ctrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Güvenli Kaydet'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Akıllı Finans Asistanı'),
        actions: [
          IconButton(
            icon: const Icon(Icons.vpn_key_outlined),
            tooltip: 'API Anahtarı Yönetimi',
            onPressed: _configureApiKey,
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              scrollDirection: Axis.horizontal,
              itemCount: _presetQuestions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ActionChip(
                label: Text(_presetQuestions[i], style: const TextStyle(fontSize: 12)),
                onPressed: () => _send(_presetQuestions[i]),
              ),
            ),
          ),
          Expanded(
            child: _messages.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Üstteki hazır sorulardan birine dokunun veya bütçenizle ilgili merak ettiğiniz soruyu aşağıya yazın.

İnternet bağlantınız olmasa bile gerçek verilerinizle anında analiz yapılır.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondaryDark),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (_, i) {
                      final m = _messages[i];
                      final isUser = m['role'] == 'user';
                      return Align(
                        alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
                          decoration: BoxDecoration(
                            color: isUser ? AppColors.accentGold : AppColors.anthraciteCard,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            m['text'] ?? '',
                            style: TextStyle(color: isUser ? AppColors.darkBg : Colors.white),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (_loading) const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _questionCtrl,
                    decoration: const InputDecoration(hintText: 'Finans asistanına sor...'),
                    onSubmitted: _send,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: () => _send(_questionCtrl.text),
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
