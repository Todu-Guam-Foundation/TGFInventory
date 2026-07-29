import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/bulletin_service.dart';
import '../theme/colors.dart';

class BulletinBoard extends StatefulWidget {
  const BulletinBoard({super.key});

  @override
  State<BulletinBoard> createState() => _BulletinBoardState();
}

class _BulletinBoardState extends State<BulletinBoard> {
  final _apiService = BulletinService();

  List<Map<String, dynamic>> _bulletinPosts = [];
  bool _isLoading = true;
  bool _isPosting = false;
  final Set<String> _deletingPosts = {};

  @override
  void initState() {
    super.initState();
    _fetchBulletins();
  }

  Future<void> _fetchBulletins() async {
    setState(() => _isLoading = true);
    try {
      final posts = await _apiService.readAllBulletinPosts();
      if (!mounted) return;
      setState(() {
        _bulletinPosts = posts;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deletePost(Map<String, dynamic> post) async {
    final postId = post['ID']?.toString() ?? post['LogID']?.toString() ?? '';

    if (_deletingPosts.contains(postId)) return;

    setState(() {
      _deletingPosts.add(postId);
    });

    final success = await _apiService.deleteBulletinPost(post);

    if (!mounted) return;

    setState(() {
      _deletingPosts.remove(postId);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success ? "Bulletin deleted!" : "Failed to delete bulletin.",
        ),
      ),
    );

    if (success) {
      await _fetchBulletins();
    }
  }

  void _showBulletinDetails(String user, String formattedDate, String note) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              user,
              style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                  fontSize: 20
              ),
            ),
            if (formattedDate.isNotEmpty)
              Text(
                formattedDate,
                style: GoogleFonts.outfit(fontSize: 14, color: Colors.grey),
              ),
          ],
        ),
        content: SingleChildScrollView(
          child: Text(
            note.isEmpty ? 'No description' : note,
            style: GoogleFonts.outfit(fontSize: 16),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              "Close",
              style: GoogleFonts.outfit(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: AppColors.red,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showBulletinDialog() async {
    final nameController = TextEditingController();
    final noteController = TextEditingController();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: AppColors.background,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Align(
                      alignment: Alignment.topRight,
                      child: IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 26,
                          color: AppColors.red,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: _isPosting ? null : () => Navigator.pop(dialogContext),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      "USER",
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.greyText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameController,
                      enabled: !_isPosting,
                      style: GoogleFonts.outfit(fontSize: 16),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.card,
                        hintText: "Your name",
                        hintStyle: GoogleFonts.outfit(color: Colors.grey.shade400, fontSize: 16),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: AppColors.border, width: 1.5),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.greenButton, width: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "NOTE",
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.greyText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: noteController,
                      maxLines: 5,
                      enabled: !_isPosting,
                      style: GoogleFonts.outfit(fontSize: 16),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.card,
                        hintText: "Enter your note here...",
                        hintStyle: GoogleFonts.outfit(color: Colors.grey.shade400, fontSize: 16),
                        contentPadding: const EdgeInsets.all(16),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: AppColors.border, width: 1.5),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.greenButton, width: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.greenButton,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        onPressed: _isPosting
                            ? null
                            : () async {
                          final user = nameController.text.trim();
                          final comment = noteController.text.trim();

                          if (user.isEmpty || comment.isEmpty) return;

                          final messenger = ScaffoldMessenger.of(context);

                          setDialogState(() => _isPosting = true);

                          final success = await _apiService.createBulletinPost(
                            user: user,
                            comment: comment,
                          );

                          if (!mounted) return;

                          Navigator.pop(dialogContext);

                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                success
                                    ? "Bulletin posted!"
                                    : "Failed to post bulletin.",
                              ),
                            ),
                          );

                          setState(() => _isPosting = false);

                          if (success) {
                            await _fetchBulletins();
                          }
                        },
                        child: _isPosting
                            ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                            : Text(
                          "Post",
                          style: GoogleFonts.outfit(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _formatDateTime(String? rawDate) {
    if (rawDate == null || rawDate.isEmpty) return '';
    try {
      final parsed = DateTime.parse(rawDate);
      final hour = parsed.hour > 12 ? parsed.hour - 12 : (parsed.hour == 0 ? 12 : parsed.hour);
      final period = parsed.hour >= 12 ? 'PM' : 'AM';
      final minute = parsed.minute.toString().padLeft(2, '0');

      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      final month = months[parsed.month - 1];

      return '$month ${parsed.day}, ${parsed.year} - $hour:$minute $period';
    } catch (_) {
      return rawDate;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Center(
              child: Text(
                "Bulletin",
                style: GoogleFonts.outfit(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                height: 45,
                width: 45,
                child: FloatingActionButton(
                  elevation: 0,
                  backgroundColor: AppColors.card,
                  onPressed: _showBulletinDialog,
                  child: const Icon(Icons.add, color: AppColors.primary),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.border,
                width: 2,
              ),
            ),
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _bulletinPosts.isEmpty
                ? Center(
                  child: Text(
                    "Bulletin posts will appear here.",
                    style: GoogleFonts.outfit(
                      color: Colors.grey,
                      fontSize: 18,
                    ),
                  ),
                )
            : ListView.builder(
              itemCount: _bulletinPosts.length,
              itemBuilder: (context, index) {
                final post = _bulletinPosts[index];
                final userName = post['User'] ?? 'Unknown User';
                final userNote = post['Comment'] ?? '';
                final rawTimestamp = post['Timestamp'];
                final formattedDate = _formatDateTime(rawTimestamp);
                final postId = post['ID']?.toString() ?? post['LogID']?.toString() ?? '';
                final isDeleting = _deletingPosts.contains(postId);

                return Card(
                  elevation: 0,
                  color: AppColors.background,
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 14, right: 10, top: 6, bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    userName,
                                    style: GoogleFonts.outfit(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  if (formattedDate.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        "•  $formattedDate",
                                        style: GoogleFonts.outfit(
                                          fontSize: 13,
                                          color: AppColors.greyText,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            IconButton(
                              icon: isDeleting
                                  ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                                  : const Icon(
                                Icons.close,
                                size: 25,
                                color: Colors.red,
                              ),
                              constraints: const BoxConstraints(),
                              padding: const EdgeInsets.all(2),
                              onPressed: isDeleting ? null : () => _deletePost(post),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        InkWell(
                          onTap: () => _showBulletinDetails(userName, formattedDate, userNote),
                          borderRadius: BorderRadius.circular(4),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(
                              userNote,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                fontSize: 15,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}