package com.proyecto.servicios.entity.sf;

import jakarta.persistence.AttributeConverter;
import jakarta.persistence.Converter;

@Converter
public class StringIntegerConverter implements AttributeConverter<String, Integer> {
    @Override
    public Integer convertToDatabaseColumn(String attribute) {
        if (attribute == null || attribute.isBlank()) {
            return null;
        }
        String digits = attribute.replaceAll("\\D", "");
        if (digits.isEmpty()) {
            return null;
        }
        return Integer.parseInt(digits);
    }

    @Override
    public String convertToEntityAttribute(Integer dbData) {
        return dbData == null ? null : String.format("%05d", dbData);
    }
}
