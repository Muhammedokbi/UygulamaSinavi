import 'dart:convert';

import 'pet.dart';

const int maxMessageChars = 4096;

class ProtocolException implements Exception {
  const ProtocolException(this.message);
  final String message;

  @override
  String toString() => 'ProtocolException: $message';
}

sealed class ClientMessage {
  const ClientMessage();
}

final class JoinQueueMessage extends ClientMessage {
  const JoinQueueMessage(this.pet);
  final PetStats pet;
}

final class AbilityMessage extends ClientMessage {
  const AbilityMessage(this.abilityId);
  final String abilityId;
}

final class LeaveQueueMessage extends ClientMessage {
  const LeaveQueueMessage();
}

/// Validates and parses one raw client frame.
ClientMessage parseClientMessage(String raw) {
  if (raw.length > maxMessageChars) {
    throw const ProtocolException('Message too large');
  }
  final decoded = jsonDecode(raw);
  if (decoded is! Map<String, dynamic>) {
    throw const ProtocolException('Message must be a JSON object');
  }
  switch (decoded['type']) {
    case 'join_queue':
      final pet = decoded['pet'];
      if (pet is! Map<String, dynamic>) {
        throw const ProtocolException('Missing pet stats');
      }
      return JoinQueueMessage(PetStats.fromJson(pet));
    case 'ability':
      final id = decoded['abilityId'];
      if (id is! String || id.isEmpty || id.length > 40) {
        throw const ProtocolException('Invalid ability id');
      }
      return AbilityMessage(id);
    case 'leave_queue':
      return const LeaveQueueMessage();
    default:
      throw const ProtocolException('Unknown message type');
  }
}

class ServerMessage {
  const ServerMessage(this.type, this.data);
  final String type;
  final Map<String, dynamic> data;
}

ServerMessage parseServerMessage(String raw) {
  final decoded = jsonDecode(raw);
  if (decoded is! Map<String, dynamic> || decoded['type'] is! String) {
    throw const ProtocolException('Invalid server message');
  }
  return ServerMessage(decoded['type'] as String, decoded);
}

String encodeServerMessage(String type, [Map<String, dynamic> body = const {}]) =>
    jsonEncode({...body, 'type': type});
