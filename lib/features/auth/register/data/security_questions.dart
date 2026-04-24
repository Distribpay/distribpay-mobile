class SecurityQuestions {
  /// Catégories + questions
  static const Map<String, List<String>> categories = {
    'Famille & enfance': [
      'Quel est le prénom de votre mère ?',
      'Quel est le prénom de votre père ?',
      'Avec qui avez-vous le plus grandi ?',
      'Quel est votre surnom d’enfance ?',
      'Quel souvenir d’enfance vous marque le plus ?',
    ],
    'Origines & lieux': [
      'Dans quel quartier ou village avez-vous grandi ?',
      'Quelle ville représente le plus votre enfance ?',
      'Où vous sentez-vous vraiment chez vous ?',
      'Quel lieu vous apaise le plus ?',
      'Quel pays africain aimeriez-vous visiter ?',
    ],
    'Parcours personnel': [
      'Quelle a été votre première activité professionnelle ?',
      'Quel métier rêviez-vous de faire enfant ?',
      'Quel défi personnel vous a le plus forgé ?',
      'Quelle personne a le plus influencé votre parcours ?',
    ],
    'Goûts & préférences': [
      'Quelle couleur préférez-vous ?',
      'Quel type de musique vous inspire le plus ?',
      'Quel plat africain aimez-vous le plus ?',
      'Quel sport ou loisir vous détend le plus ?',
    ],
    'Rêves & projections': [
      'Quel pays rêvez-vous de visiter ?',
      'Où aimeriez-vous vivre plus tard ?',
      'Quel est votre plus grand rêve personnel ?',
      'Que souhaitez-vous accomplir dans les prochaines années ?',
    ],
    'Relations & valeurs': [
      'Quelle valeur guide vos relations ?',
      'Qu’est-ce qui vous rassure le plus ?',
      'Quelle qualité appréciez-vous le plus chez une personne ?',
      'Qui compte le plus pour vous aujourd’hui ?',
    ],
  };

  /// 🔎 RETROUVER LA CATÉGORIE D’UNE QUESTION
  static String? findCategory(String question) {
    for (final entry in categories.entries) {
      if (entry.value.contains(question)) {
        return entry.key;
      }
    }
    return null;
  }

  /// 📋 LISTE PLATE (utile pour step 3)
  static List<String> get allQuestions =>
      categories.values.expand((q) => q).toList();
}
