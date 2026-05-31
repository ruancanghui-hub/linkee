class UserInfo {
  UserInfo({
    this.account,
    this.authToken,
    this.isVip = false,
    this.vipProductId,
    this.vipGrantedAt,
  });

  final Account? account;
  final String? authToken;
  final bool isVip;
  final String? vipProductId;
  final String? vipGrantedAt;

  factory UserInfo.fromJson(Map<String, dynamic> json) => UserInfo(
    account: json['account'] != null
        ? Account.fromJson(json['account'] as Map<String, dynamic>)
        : null,
    authToken: json['token'] != null ? json['token'] as String : null,
    isVip: json['is_vip'] as bool? ?? false,
    vipProductId: json['vip_product_id'] as String?,
    vipGrantedAt: json['vip_granted_at'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'account': account?.toJson(),
    'token': authToken,
    'is_vip': isVip,
    'vip_product_id': vipProductId,
    'vip_granted_at': vipGrantedAt,
  };
}

class Account {
  Account({
    this.id,
    this.nickname,
    this.description,
    this.email,
    this.handle,
    this.completed,
    this.gender,
    this.birthday,
    this.photos,
    this.requestId,
    this.applyTs,
    this.isFriend,
  });

  final String? id;
  final String? nickname;
  final String? description;
  final String? email;
  final int? handle;
  final int? completed;
  final int? gender;
  final String? birthday;
  final List<Photo>? photos;

  final int? requestId;
  final String? applyTs;
  final int? isFriend;

  String? get avatarUrl =>
      (photos?.isNotEmpty ?? false) ? photos?.first.url : null;

  int? get age => birthday != null
      ? DateTime.now().year - DateTime.parse(birthday!).year
      : null;

  factory Account.fromJson(Map<String, dynamic> json) => Account(
    id: json['id'] as String?,
    nickname: json['nickname'] as String?,
    description: json['description'] as String?,
    email: json['email'] as String?,
    handle: json['handle'] as int?,
    completed: json['completed'] as int?,
    gender: json['gender'] as int?,
    birthday: json['birthday'] as String?,
    photos: json['photos'] != null
        ? List<Photo>.from(
            (json['photos'] as List).map(
              (x) => Photo.fromJson(x as Map<String, dynamic>),
            ),
          )
        : null,
    requestId: json['request_id'] as int?,
    applyTs: json['apply_ts']?.toString(),
    isFriend: json['is_friend'] as int?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nickname': nickname,
    'description': description,
    'email': email,
    'handle': handle,
    'completed': completed,
    'gender': gender,
    'birthday': birthday,
    'photos': photos?.map((x) => x.toJson()).toList(),
    'request_id': requestId,
    'apply_ts': applyTs,
    'is_friend': isFriend,
  };

  Account copyWith({String? nickname, String? email, String? description}) {
    return Account(
      id: id,
      nickname: nickname ?? this.nickname,
      description: description ?? this.description,
      email: email ?? this.email,
      handle: handle,
      completed: completed,
      gender: gender,
      birthday: birthday,
      photos: photos,
      requestId: requestId,
      applyTs: applyTs,
      isFriend: isFriend,
    );
  }
}

class Photo {
  Photo({this.url, this.order});

  final String? url;
  final int? order;

  factory Photo.fromJson(Map<String, dynamic> json) =>
      Photo(url: json['url'] as String?, order: json['order'] as int?);

  Map<String, dynamic> toJson() => {'url': url, 'order': order};
}
