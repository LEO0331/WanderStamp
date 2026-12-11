import 'package:flutter/material.dart';
import '../models/postcard.dart';

class PostcardCard extends StatelessWidget {
  final PublicPostcard postcard;
  final int? queuePosition;

  const PostcardCard({
    super.key,
    required this.postcard,
    this.queuePosition,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ExpansionTile(
        leading: _getStatusIcon(),
        title: Text(postcard.warmthId),
        subtitle: Text(
          postcard.status == 'sent' && postcard.sentCity != null
              ? "From: ${postcard.sentCity}"
              : postcard.campaign != null && postcard.campaign!.isNotEmpty
              ? "${postcard.campaign} • ${postcard.topic}"
              : "Topic: ${postcard.topic}",
        ),
        children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Status: ${postcard.status.toUpperCase()}",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _getStatusColor(postcard.status),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    "Journey Stage: ${postcard.stage.toUpperCase()}",
                    style: const TextStyle(fontSize: 12, color: Colors.black87),
                  ),
                  const SizedBox(height: 6),
                  _buildJourneyTimeline(postcard.stage),
                  const SizedBox(height: 8),
                  SelectableText('Tracking ID: ${postcard.id}'),
                  if (postcard.requestDate != null)
                    Text(
                      "Requested on: ${postcard.requestDate!.toString().substring(0, 10)}",
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  if (queuePosition != null && postcard.status == 'pending')
                    Text(
                      "Queue position: #$queuePosition",
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  if (postcard.etaDays != null)
                    Text(
                      "Estimated arrival: ${postcard.etaDays} day(s)",
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),

                  if (postcard.status == 'sent' && postcard.sentDate != null)
                    Text(
                      "Sent on: ${postcard.sentDate.toString().substring(0, 10)} ${postcard.sentCity != null ? 'from ${postcard.sentCity}' : ''}",
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  if (postcard.travelerNote != null &&
                      postcard.travelerNote!.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        "Traveler note: ${postcard.travelerNote!}",
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  if (postcard.travelerPhotoUrl != null &&
                      postcard.travelerPhotoUrl!.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          postcard.travelerPhotoUrl!,
                          height: 120,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  if (postcard.status == 'received')
                    const Text(
                      "Arrived safely! ❤️",
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.pink,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    if (status == 'received') return Colors.pink;
    if (status == 'sent') return Colors.green;
    return Colors.orange;
  }

  Widget _getStatusIcon() {
    switch (postcard.status) {
      case 'sent':
        return const CircleAvatar(
          backgroundColor: Colors.green,
          child: Icon(Icons.airplanemode_active, color: Colors.white, size: 18),
        );
      case 'received':
        return const CircleAvatar(
          backgroundColor: Colors.pink,
          child: Icon(Icons.favorite, color: Colors.white, size: 18),
        );
      default:
        return const CircleAvatar(
          backgroundColor: Colors.orange,
          child: Icon(Icons.hourglass_empty, color: Colors.white, size: 18),
        );
    }
  }

  Widget _buildJourneyTimeline(String stage) {
    const stages = ['requested', 'writing', 'packed', 'sent', 'received'];
    final stageIndex = stages.indexOf(stage);
    return Row(
      children: List.generate(stages.length, (index) {
        final reached = stageIndex >= index || (stageIndex == -1 && index == 0);
        return Expanded(
          child: Container(
            margin: EdgeInsets.only(right: index == stages.length - 1 ? 0 : 4),
            height: 6,
            decoration: BoxDecoration(
              color: reached ? Colors.amber : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        );
      }),
    );
  }

}
