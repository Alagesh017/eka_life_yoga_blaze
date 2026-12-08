
import '../../../app/core/http_client_interface/api_client.dart';
import '../../../app/core/http_client_interface/models/request_object.dart';
import 'package:get/get.dart';
import '../modal/select_days_entity.dart';

class SelectDaysService extends GetxService {
  final APIClient _api;
  SelectDaysService(this._api);

  Future<List<SelectDaysEntity>> fetchDays() async {
    
    const req = RequestObject(
      uri: '/day',                 
      headers: {'Accept': 'application/json'},
    );

    
    final res = await _api.get(req, protected: false);

    
    final dynamic data = res;
    List<dynamic> list;
    if (data is List) {
      list = data;
    } else if (data is Map && data['data'] is List) {
      list = List<dynamic>.from(data['data'] as List);
    } else if (data is Map && data['results'] is List) {
      list = List<dynamic>.from(data['results'] as List);
    } else {
      return <SelectDaysEntity>[];
    }

    
    return list
        .whereType<Map<String, dynamic>>()
        .map(SelectDaysEntity.fromMap)
        .toList();
  }
}
