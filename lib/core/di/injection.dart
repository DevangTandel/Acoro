import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:ispend/core/di/injection.config.dart';

final GetIt getIt = GetIt.instance;

@InjectableInit(
  initializerName: 'init',
  preferRelativeImports: false,
  asExtension: true,
)
Future<void> configureDependencies() async => getIt.init();
