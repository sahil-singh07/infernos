package com.infernos.mvp;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import static org.junit.jupiter.api.Assertions.*;
@SpringBootTest(properties={"spring.datasource.url=jdbc:h2:mem:upgrade;MODE=PostgreSQL;DB_CLOSE_DELAY=-1","app.admin-password=sample-test-password","app.jwt-secret=01234567890123456789012345678901","VAPID_PUBLIC_KEY=","VAPID_PRIVATE_KEY="})
class UpgradeTest {
 @Autowired MvpController controller;
 @Autowired JdbcTemplate db;
 @Test void deleteUndoAndReplace(){
  var score=new MvpController.Score("Sahil",new BigDecimal("85.5"),BigDecimal.ZERO,BigDecimal.ZERO,BigDecimal.ZERO);
  var game=new MvpController.Game("V2-TEST",LocalDate.of(2027,1,1),"Demo",List.of(score));
  controller.create(game);
  assertEquals(1,controller.leaderboard().size());
  controller.remove(game.id());
  assertTrue(controller.leaderboard().isEmpty());
  assertEquals(1,controller.deleted().size());
  controller.undo(game.id());
  assertEquals(0,controller.leaderboard().getFirst().mvp().compareTo(score.mvp()));
  assertTrue(controller.deleted().isEmpty());
  controller.replace(game.id(),game);
  assertEquals(1,controller.leaderboard().size());
  assertEquals(4,controller.activity().size());
 }
}
