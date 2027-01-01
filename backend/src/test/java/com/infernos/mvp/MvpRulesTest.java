package com.infernos.mvp;
import org.junit.jupiter.api.Test;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import static org.junit.jupiter.api.Assertions.*;
class MvpRulesTest {
    MvpController.Score score(String name){
        return new MvpController.Score(
            name,
            new BigDecimal("85.5"),
            BigDecimal.ZERO,
            BigDecimal.ZERO,
            BigDecimal.ZERO
        );
    } MvpController.Game game(List<MvpController.Score> scores){
        return new MvpController.Game("INF-001",LocalDate.of(2027,1,1),"Demo",scores);
    } @Test void valid(){
        assertDoesNotThrow(()->MvpController.validate(game(List.of(score("Harry")))));
    } @Test void duplicate(){
        assertThrows(
            org.springframework.web.server.ResponseStatusException.class,
            ()->MvpController.validate(game(List.of(score("Harry"),score(" HARRY "))))
        );
    } @Test void normalized(){
        assertEquals("harry smith",MvpController.key(" Harry   Smith "));
    } @Test void empty(){
        assertThrows(
            org.springframework.web.server.ResponseStatusException.class,
            ()->MvpController.validate(game(List.of()))
        );
    }
}
