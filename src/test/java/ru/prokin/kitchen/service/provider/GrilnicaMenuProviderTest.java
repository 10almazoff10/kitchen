package ru.prokin.kitchen.service.provider;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import ru.prokin.kitchen.dto.MenuItemVariantDto;
import ru.prokin.kitchen.dto.ParsedMenuItemDto;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

class GrilnicaMenuProviderTest {

    private ObjectMapper objectMapper;
    private GrilnicaMenuProvider provider;

    @BeforeEach
    void setUp() {
        objectMapper = new ObjectMapper();
        provider = new GrilnicaMenuProvider(objectMapper);
    }

    @Test
    void supportsGrilnicaUrls() {
        assertTrue(provider.supports("https://barnaul.grilnica.ru"));
        assertTrue(provider.supports("https://barnaul.grilnica.ru/menu/rolls"));
        assertTrue(provider.supports("https://grilnica.ru"));
        assertTrue(provider.supports("https://novosibirsk.grilnica.ru"));
        assertFalse(provider.supports("https://dodopizza.ru"));
        assertFalse(provider.supports("https://eda.yandex.ru"));
        assertFalse(provider.supports(null));
        assertFalse(provider.supports(""));
    }

    @Test
    void calculatesVariantWeightsUsingWeightMap() throws Exception {
        String prodJson = """
                {
                  "productId": "prod-1",
                  "name": "Царская",
                  "price": 280,
                  "productVariants": [
                    {"productVariantId": "v-m", "price": 280, "weight": 0.23, "optionIds": ["opt-m"]},
                    {"productVariantId": "v-l", "price": 330, "weight": 0.305, "optionIds": ["opt-l"]},
                    {"productVariantId": "v-xxl", "price": 380, "weight": 0.38, "optionIds": ["opt-xxl"]}
                  ],
                  "optionCategories": [
                    {
                      "optionCategoryId": "cat-size",
                      "name": "Размер",
                      "isProductVariantDefine": true,
                      "options": [
                        {"optionId": "opt-m", "name": "M", "price": 0, "restrictions": {"isDefault": true}},
                        {"optionId": "opt-l", "name": "L", "price": 0, "restrictions": {"isDefault": false}},
                        {"optionId": "opt-xxl", "name": "XXL", "price": 0, "restrictions": {"isDefault": false}}
                      ]
                    },
                    {
                      "optionCategoryId": "cat-sauce",
                      "name": "Соус",
                      "isProductVariantDefine": false,
                      "options": [
                        {"optionId": "opt-sauce-classic", "name": "Классический", "price": 0, "restrictions": {"isDefault": true}},
                        {"optionId": "opt-sauce-garlic", "name": "Чесночный", "price": 0, "restrictions": {"isDefault": false}}
                      ]
                    }
                  ]
                }
                """;

        Map<String, List<GrilnicaMenuProvider.WeightEntry>> weightMap = Map.of(
                "opt-sauce-classic", List.of(
                        new GrilnicaMenuProvider.WeightEntry(null, 0.02),
                        new GrilnicaMenuProvider.WeightEntry("opt-m", 0.07),
                        new GrilnicaMenuProvider.WeightEntry("opt-l", 0.095),
                        new GrilnicaMenuProvider.WeightEntry("opt-xxl", 0.12)
                )
        );

        JsonNode prodNode = objectMapper.readTree(prodJson);
        ParsedMenuItemDto dto = provider.mapProductToDto(prodNode, "Шаурма", weightMap);

        assertNotNull(dto);
        assertNotNull(dto.getVariants());
        assertEquals(3, dto.getVariants().size());

        Map<String, String> weightByVariant = dto.getVariants().stream()
                .collect(java.util.stream.Collectors.toMap(MenuItemVariantDto::getName, MenuItemVariantDto::getWeight));

        assertEquals("300 г", weightByVariant.get("M"));
        assertEquals("400 г", weightByVariant.get("L"));
        assertEquals("500 г", weightByVariant.get("XXL"));
    }

    @Test
    void fetchMenuSmokeTest() {
        List<ParsedMenuItemDto> items = provider.getMenu("https://barnaul.grilnica.ru");
        assertNotNull(items);
        assertFalse(items.isEmpty(), "Меню Грильницы не должно быть пустым");

        ParsedMenuItemDto first = items.get(0);
        assertNotNull(first.getTitle());
        assertNotNull(first.getPrice());
        assertNotNull(first.getCategory());
        assertNotNull(first.getName());

        // Проверяем, что для шаурмы вес вариантов M/L/XXL рассчитан с учётом weight-map (300/400/500 г)
        ParsedMenuItemDto shawarma = items.stream()
                .filter(i -> "Шаурма".equalsIgnoreCase(i.getCategory()) && i.getVariants() != null && i.getVariants().size() == 3)
                .findFirst()
                .orElseThrow(() -> new AssertionError("Ожидалась хотя бы одна шаурма с 3 вариантами"));

        Map<String, String> weights = shawarma.getVariants().stream()
                .collect(java.util.stream.Collectors.toMap(MenuItemVariantDto::getName, MenuItemVariantDto::getWeight));
        assertEquals("300 г", weights.get("M"));
        assertEquals("400 г", weights.get("L"));
        assertEquals("500 г", weights.get("XXL"));
    }
}
