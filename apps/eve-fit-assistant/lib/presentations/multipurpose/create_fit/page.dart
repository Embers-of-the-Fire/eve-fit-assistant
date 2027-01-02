import "package:eve_fit_assistant/presentations/multipurpose/create_fit/selector.dart";
import "package:flutter/material.dart";

class MultipurposeFitCreationPage extends StatelessWidget {
  const MultipurposeFitCreationPage({super.key});

  @override
  Widget build(BuildContext context) => const ShipFitCreationSelector();
}

class MultipurposeFitCreationDetailsPage extends StatelessWidget {
  const MultipurposeFitCreationDetailsPage({required this.shipId, super.key});
  final int shipId;
  @override
  Widget build(BuildContext context) => ShipFitCreationSelector(initialShipId: shipId);
}
