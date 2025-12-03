import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/admin_message.dart';
import '../services/admin_communication_service.dart';

class AdminCommunicationScreen extends StatefulWidget {
  final String? targetType; // 'report', 'comment', 'submission', null (all)
  final String? targetId;

  const AdminCommunicationScreen({
    super.key,
    this.targetType,
    this.targetId,
  });

  @override
  State<AdminCommunicationScreen> createState() =>
      _AdminCommunicationScreenState();
}

class _AdminCommunicationScreenState extends State<AdminCommunicationScreen> {
  final TextEditingController _messageController = TextEditingController();
  List<AdminMessage> _messages = [];
  bool _isLoading = true;
  String _selectedType = 'All';

  @override
  void initState() {
    super.initState();
    if (widget.targetType != null) {
      _selectedType = widget.targetType!;
    }
    _loadMessages();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    setState(() => _isLoading = true);
    final messages = await AdminCommunicationService.getMessages();
    setState(() {
      _messages = messages;
      _isLoading = false;
    });
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    try {
      await AdminCommunicationService.sendMessage(
        type: widget.targetType ?? 'general',
        targetId: widget.targetId ?? 'general',
        message: _messageController.text.trim(),
        userId: widget.targetId,
      );

      _messageController.clear();
      _loadMessages();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pesan berhasil dikirim'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _sendBroadcast() async {
    if (_messageController.text.trim().isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kirim Broadcast'),
        content: const Text(
          'Pesan ini akan dikirim ke semua user. Lanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kirim'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await AdminCommunicationService.sendMessage(
        type: 'general',
        targetId: 'broadcast',
        message: _messageController.text.trim(),
        userId: null, // null = broadcast
      );

      _messageController.clear();
      _loadMessages();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Broadcast berhasil dikirim'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'report_reply':
        return 'Balasan Laporan';
      case 'comment_reply':
        return 'Balasan Komentar';
      case 'submission_reply':
        return 'Balasan Submission';
      case 'general':
        return 'Pesan Umum';
      default:
        return type;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'report_reply':
        return Icons.flag;
      case 'comment_reply':
        return Icons.comment;
      case 'submission_reply':
        return Icons.article;
      case 'general':
        return Icons.message;
      default:
        return Icons.message;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredMessages = _selectedType == 'All'
        ? _messages
        : _messages.where((m) => m.type == _selectedType).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Komunikasi Admin'),
        actions: [
          if (widget.targetType == null)
            PopupMenuButton<String>(
              onSelected: (value) {
                setState(() {
                  _selectedType = value;
                });
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'All', child: Text('Semua')),
                const PopupMenuItem(
                  value: 'report_reply',
                  child: Text('Balasan Laporan'),
                ),
                const PopupMenuItem(
                  value: 'comment_reply',
                  child: Text('Balasan Komentar'),
                ),
                const PopupMenuItem(
                  value: 'submission_reply',
                  child: Text('Balasan Submission'),
                ),
                const PopupMenuItem(
                  value: 'general',
                  child: Text('Pesan Umum'),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          // Message List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredMessages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.message_outlined,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Belum ada pesan',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadMessages,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredMessages.length,
                      itemBuilder: (context, index) {
                        final message = filteredMessages[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(context).primaryColor,
                              child: Icon(
                                _getTypeIcon(message.type),
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              _getTypeLabel(message.type),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(message.message),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Text(
                                      'Oleh: ${message.adminName}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      DateFormat('dd MMM yyyy HH:mm')
                                          .format(message.createdAt),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            trailing: message.isRead
                                ? null
                                : Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: Colors.blue,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                            onTap: () async {
                              await AdminCommunicationService.markAsRead(
                                message.id,
                              );
                              _loadMessages();
                            },
                          ),
                        );
                      },
                    ),
                  ),
          ),

          // Input Area
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey[300]!,
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              children: [
                TextField(
                  controller: _messageController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: widget.targetId == null
                        ? 'Tulis pesan atau broadcast...'
                        : 'Tulis balasan...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (widget.targetId == null)
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _sendBroadcast,
                          icon: const Icon(Icons.broadcast_on_personal),
                          label: const Text('Broadcast'),
                        ),
                      ),
                    if (widget.targetId == null) const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: _sendMessage,
                        icon: const Icon(Icons.send),
                        label: const Text('Kirim'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

