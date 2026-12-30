enum AbilityKind { strike, shield }

class Ability {
  const Ability({
    required this.id,
    required this.name,
    required this.kind,
    required this.power,
    required this.energyCost,
    required this.cooldown,
  });

  final String id;
  final String name;
  final AbilityKind kind;
  final double power;
  final double energyCost;

  /// Seconds before the ability can be used again.
  final double cooldown;
}

const Map<String, Ability> abilityCatalog = {
  'ember_lash': Ability(
    id: 'ember_lash',
    name: 'Ember Lash',
    kind: AbilityKind.strike,
    power: 18,
    energyCost: 25,
    cooldown: 1.5,
  ),
  'thunder_fang': Ability(
    id: 'thunder_fang',
    name: 'Thunder Fang',
    kind: AbilityKind.strike,
    power: 32,
    energyCost: 45,
    cooldown: 4,
  ),
  'frost_bulwark': Ability(
    id: 'frost_bulwark',
    name: 'Frost Bulwark',
    kind: AbilityKind.shield,
    power: 30,
    energyCost: 20,
    cooldown: 5,
  ),
};
