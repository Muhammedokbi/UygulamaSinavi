import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../data/topluluk.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import 'photo_viewer.dart';
import 'post_card.dart';

/// Tek paylaşım ve yanıtları. Silinince kendiliğinden kapanır.
class PostScreen extends StatefulWidget {
  final DateTime at;
  const PostScreen({super.key, required this.at});
  @override
  State<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends State<PostScreen> {
  final _reply = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _reply.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _send(Post post) async {
    final store = StoreScope.of(context);
    final ok = await confirm(context,
        title: 'Yanıtı paylaşmak istediğine emin misin?',
        text: 'Yanıt bu paylaşımın altına eklenir ve bu telefonda durur.',
        action: 'Evet, paylaş');
    if (!ok || !mounted) return;
    final text = _reply.text.trim();
    _reply.clear();
    _focus.unfocus();
    final now = store.postAt(post.at);
    if (now != null) {
      await store.updatePost(
          now.copyWith(replies: [...now.replies, PostReply(DateTime.now(), text)]));
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final post = store.postAt(widget.at);
    if (post == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
          Navigator.of(context).pop();
        }
      });
      return const Scaffold();
    }
    final tag = tagLabel(post.tag);
    return Scaffold(
      appBar: AppBar(
          backgroundColor: MFColors.bg,
          title: const Text('Paylaşım', style: TextStyle(fontWeight: FontWeight.w800))),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Avatar(size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(store.profile.name,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        Text(store.handle, style: MFText.muted),
                      ]),
                    ),
                    PostMenu(post: post),
                  ]),
                  const SizedBox(height: 14),
                  PostContent(
                      post: post,
                      textSize: 18,
                      onPhoto: (i) => showPhotos(context, postImages(context, post), i)),
                  const SizedBox(height: 14),
                  Text('${postDate(post.at)}${tag.isEmpty ? '' : ' · $tag'}', style: MFText.muted),
                  const SizedBox(height: 10),
                  Divider(height: 1, color: MFColors.line),
                  PostActions(post: post, onReply: _focus.requestFocus),
                ]),
              ),
              Divider(height: 1, color: MFColors.line),
              for (final r in post.replies)
                FeedRow(
                  leading: const Avatar(size: 40),
                  name: store.profile.name,
                  detail: shortAge(r.at),
                  trailing: IconButton(
                      tooltip: 'Yanıtı sil',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => store.updatePost(post.copyWith(
                          replies: post.replies.where((x) => x != r).toList())),
                      icon: Icon(Icons.close_rounded, size: 18, color: MFColors.textSoft)),
                  children: [PostText(r.text), const SizedBox(height: 12)],
                ),
              const SizedBox(height: 20),
            ]),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: MFColors.line))),
            child: Row(children: [
              const Avatar(size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _reply,
                  focusNode: _focus,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 280,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                      hintText: 'Yanıtını yaz',
                      counterText: '',
                      isDense: true),
                ),
              ),
              IconButton(
                  tooltip: 'Yanıtı paylaş',
                  onPressed: _reply.text.trim().isEmpty ? null : () => _send(post),
                  icon: Icon(Icons.send_rounded,
                      color: _reply.text.trim().isEmpty ? MFColors.textSoft : MFColors.bright)),
            ]),
          ),
        ]),
      ),
    );
  }
}
