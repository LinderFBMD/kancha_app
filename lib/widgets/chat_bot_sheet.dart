import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../core/app_colors.dart';
import '../services/gemini_service.dart';

class ChatBotSheet extends StatefulWidget {
  const ChatBotSheet({super.key});

  @override
  State<ChatBotSheet> createState() => _ChatBotSheetState();
}

class _ChatBotSheetState extends State<ChatBotSheet> {
  final _geminiService = GeminiService();
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  late final ChatSession _chatSession;
  
  // Lista de mensajes. Usamos un Map simple: {'role': 'user'/'model', 'text': '...'}
  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _chatSession = _geminiService.startChat();
    // Mensaje de bienvenida
    _messages.add({
      'role': 'model', 
      'text': '¡Hola! Soy tu asistente de Kancha. ¿En qué puedo ayudarte hoy? ⚽'
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isLoading) return;

    // 1. Agregar mensaje del usuario
    setState(() {
      _messages.add({'role': 'user', 'text': text});
      _isLoading = true;
      _controller.clear();
    });
    _scrollToBottom();

    // 2. Agregar un mensaje vacío para el modelo (se llenará con el stream)
    setState(() => _messages.add({'role': 'model', 'text': ''}));
    final modelMessageIndex = _messages.length - 1;

    try {
      // 3. Iniciar el stream
      final stream = _geminiService.sendMessageStream(_chatSession, text);
      
      await for (final chunk in stream) {
        if (!mounted) return;
        setState(() {
          // Concatenar el nuevo pedacito de texto al mensaje del modelo
          _messages[modelMessageIndex]['text'] = 
              (_messages[modelMessageIndex]['text']! + chunk);
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages[modelMessageIndex]['text'] = 
            'Lo siento, ha ocurrido un error de conexión. Por favor, inténtalo de nuevo. 😔';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    // Esperamos un frame para que el layout se actualice antes de hacer scroll
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.80, // Un poco más alto
      decoration: const BoxDecoration(
        color: KColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Cabecera del chat
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              border: Border(bottom: BorderSide(color: KColors.border)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: KColors.primaryLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.smart_toy_outlined, color: KColors.primary, size: 22),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Asistente Kancha', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: KColors.textDark)),
                    Text('En línea', style: TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.w600)),
                  ],
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context), 
                  icon: const Icon(Icons.close, color: KColors.textMuted)
                ),
              ],
            ),
          ),
          
          // Lista de mensajes
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg['role'] == 'user';
                final text = msg['text'] ?? '';
                
                // Si es el mensaje del modelo y está vacío, mostramos el indicador de escritura
                if (!isUser && text.isEmpty && _isLoading) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TypingIndicator(),
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6.0),
                  child: Align(
                    alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.80,
                      ),
                      decoration: BoxDecoration(
                        color: isUser ? KColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(18).copyWith(
                          bottomRight: isUser ? Radius.zero : const Radius.circular(18),
                          bottomLeft: isUser ? const Radius.circular(18) : Radius.zero,
                        ),
                        boxShadow: [
                          if (!isUser) BoxShadow(
                            color: Colors.black.soft(0.05), 
                            blurRadius: 4, 
                            offset: const Offset(0, 2)
                          )
                        ]
                      ),
                      child: Text(
                        text,
                        style: TextStyle(
                          color: isUser ? Colors.white : KColors.textDark,
                          fontSize: 15.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          
          // Barra de entrada de texto (Soporta el teclado)
          Container(
            padding: EdgeInsets.only(
              left: 16, right: 16, top: 8, 
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    onSubmitted: (_) => _sendMessage(),
                    textInputAction: TextInputAction.send,
                    decoration: InputDecoration(
                      hintText: 'Escribe tu mensaje...',
                      filled: true,
                      fillColor: KColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30), 
                        borderSide: BorderSide.none
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 22,
                  backgroundColor: _isLoading ? Colors.grey.shade300 : KColors.primary,
                  child: IconButton(
                    icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    onPressed: _isLoading ? null : _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Widget para el indicador de "escribiendo..." animado
class TypingIndicator extends StatefulWidget {
  const TypingIndicator({super.key});
  
  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this, 
      duration: const Duration(seconds: 1)
    )..repeat();
  }
  
  @override
  void dispose() { 
    _controller.dispose(); 
    super.dispose(); 
  }
  
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(18).copyWith(bottomLeft: Radius.zero),
        boxShadow: [
          BoxShadow(color: Colors.black.soft(0.05), blurRadius: 4, offset: const Offset(0, 2))
        ]
      ),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final activeDot = (_controller.value * 3).floor() % 3;
          
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                '•',
                style: TextStyle(
                  fontSize: 24,
                  height: 0.5,
                  color: i == activeDot ? KColors.primary : KColors.primaryLight,
                ),
              ),
            )),
          );
        },
      ),
    );
  }
}