import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/catalog.dart';
import '../models/service_offering.dart';

/// An icon and tone for a niche. Niches come from the API, so this matches
/// on words in the name and falls back to a sparkle.
(IconData, IconTone) nicheVisual(Niche? niche) {
  final text = '${niche?.slug ?? ''} ${niche?.name ?? ''}'.toLowerCase();
  bool has(List<String> words) => words.any(text.contains);
  if (has(['fashion', 'style', 'cloth'])) return (Icons.checkroom_rounded, IconTone.pink);
  if (has(['beauty', 'makeup', 'skin'])) return (Icons.face_retouching_natural_rounded, IconTone.pink);
  if (has(['travel', 'trip'])) return (Icons.flight_takeoff_rounded, IconTone.blue);
  if (has(['food', 'cook', 'recipe'])) return (Icons.restaurant_rounded, IconTone.orange);
  if (has(['fitness', 'gym', 'health', 'sport'])) return (Icons.fitness_center_rounded, IconTone.green);
  if (has(['tech', 'gadget', 'gaming', 'game'])) return (Icons.laptop_mac_rounded, IconTone.purple);
  if (has(['finance', 'money', 'business'])) return (Icons.trending_up_rounded, IconTone.green);
  if (has(['education', 'learn', 'study'])) return (Icons.school_rounded, IconTone.blue);
  if (has(['parent', 'family', 'kid'])) return (Icons.family_restroom_rounded, IconTone.orange);
  if (has(['music', 'dance', 'art'])) return (Icons.music_note_rounded, IconTone.purple);
  if (has(['comedy', 'entertain'])) return (Icons.theater_comedy_rounded, IconTone.orange);
  if (has(['lifestyle', 'life'])) return (Icons.spa_rounded, IconTone.pink);
  return (Icons.auto_awesome_rounded, IconTone.purple);
}

(IconData, IconTone) serviceVisual(ServiceType type) => switch (type) {
  ServiceType.reel => (Icons.movie_creation_rounded, IconTone.pink),
  ServiceType.story => (Icons.amp_stories_rounded, IconTone.orange),
  ServiceType.post => (Icons.image_rounded, IconTone.blue),
  ServiceType.collaboration => (Icons.handshake_rounded, IconTone.green),
  ServiceType.combo => (Icons.auto_awesome_rounded, IconTone.purple),
  ServiceType.other => (Icons.work_rounded, IconTone.purple),
};
