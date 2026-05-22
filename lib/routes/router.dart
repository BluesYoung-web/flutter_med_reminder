/*
 * @Author: zhangyang
 * @Date: 2026-05-20 13:07:17
 * @LastEditTime: 2026-05-20 13:56:31
 * @Description:
 */
import '/resources/pages/not_found_page.dart';
import '/resources/pages/home_page.dart';
import '/resources/pages/medicine_list_page.dart';
import '/resources/pages/add_medicine_page.dart';
import 'package:nylo_framework/nylo_framework.dart';

/* App Router
|--------------------------------------------------------------------------
| * [Tip] Create pages faster 🚀
| Terminal: "metro make:page profile_page"

| Learn more https://nylo.dev/docs/7.x/router
|-------------------------------------------------------------------------- */

appRouter() => nyRoutes((router) {
  router.add(HomePage.path).initialRoute();
  router.add(MedicineListPage.path);
  router.add(AddMedicinePage.path);

  router.add(NotFoundPage.path).unknownRoute();
});
