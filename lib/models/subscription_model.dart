class PlanModel {
  String name;
  String price;
  List<PlanOption> options;

  PlanModel({
    required this.name,
    required this.price,
    required this.options,
  });
}

class PlanOption {
  String name;
  bool enabled;

  PlanOption({
    required this.name,
    required this.enabled,
  });
}

List<PlanModel> getSubscriptions() => [
      PlanModel(name: "Subscription Plan level 1", price: "1200 DA", options: [
        PlanOption(name: "Basic information", enabled: true),
        PlanOption(name: "Car pictures", enabled: false),
        PlanOption(name: "additional information", enabled: false)
      ]),
      PlanModel(name: "Subscription Plan level 2", price: "1800 DA", options: [
        PlanOption(name: "Basic information", enabled: true),
        PlanOption(name: "Car pictures", enabled: true),
        PlanOption(name: "additional information", enabled: false)
      ]),
      PlanModel(name: "Subscription Plan level 3", price: "2500 DA", options: [
        PlanOption(name: "Basic information", enabled: true),
        PlanOption(name: "Car pictures", enabled: true),
        PlanOption(name: "additional information", enabled: true)
      ]),
    ];
