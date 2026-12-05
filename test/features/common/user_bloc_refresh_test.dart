import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustadia_user_app/core/enums/status.dart';
import 'package:ustadia_user_app/features/common/data/datasources/user_remote_data_source.dart';
import 'package:ustadia_user_app/features/common/data/models/user_profile_model.dart';
import 'package:ustadia_user_app/features/common/presentation/bloc/user_bloc/user_bloc.dart';
import 'package:ustadia_user_app/features/common/presentation/bloc/user_bloc/user_event.dart';
import 'package:ustadia_user_app/features/common/presentation/bloc/user_bloc/user_state.dart';

class _FakeUserRemote extends UserRemoteDataSource {
  _FakeUserRemote() : super(dio: Dio());

  String xp = '10';
  bool fail = false;
  int calls = 0;

  @override
  Future<UserProfileModel> fetchProfile() async {
    calls++;
    if (fail) throw DioException(requestOptions: RequestOptions(path: '/users/profile'));
    return UserProfileModel.fromJson({'id': 'user-1', 'roles': ['user'], 'xp': xp});
  }
}

void main() {
  late _FakeUserRemote remote;
  late UserBloc bloc;

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() {
    remote = _FakeUserRemote();
    bloc = UserBloc(userRemoteDataSource: remote);
  });

  tearDown(() => bloc.close());

  test('a refresh shows the XP earned since the profile was loaded', () async {
    bloc.add(const UserProfileRequested());
    await settle();
    expect(bloc.state.profile?.xp, '10');

    remote.xp = '16';
    final states = <UserState>[];
    final sub = bloc.stream.listen(states.add);
    bloc.add(const UserProfileRefreshed());
    await settle();
    await sub.cancel();

    expect(bloc.state.profile?.xp, '16');
    // No loading flash on the profile card.
    expect(states.map((state) => state.status), isNot(contains(Status.loading)));
  });

  test('a failed refresh keeps the profile and shows no error', () async {
    bloc.add(const UserProfileRequested());
    await settle();

    remote.fail = true;
    bloc.add(const UserProfileRefreshed());
    await settle();

    expect(bloc.state.status, Status.success);
    expect(bloc.state.profile?.xp, '10');
    expect(bloc.state.errorMessage, isNull);
  });

  test('nothing is loaded while signed out', () async {
    bloc.add(const UserProfileRefreshed());
    await settle();

    expect(remote.calls, 0);
    expect(bloc.state.profile, isNull);
  });
}
