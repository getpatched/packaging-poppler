#!/usr/bin/env bash
set -euo pipefail
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cat > "$work/consumer.cc" <<'CPP'
#include <poppler-document.h>
#include <memory>
#include <string>
int main() {
    const std::string header = "%PDF-1.4\n";
    std::string pdf = header;
    std::string xref = "xref\n0 4\n0000000000 65535 f \n";
    const char* objects[] = {
        "<< /Type /Catalog /Pages 2 0 R >>",
        "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
        "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 72 72] /Resources << >> >>"
    };
    int id = 0;
    for (auto object : objects) {
        auto offset = std::to_string(pdf.size());
        xref += std::string(10 - offset.size(), '0') + offset + " 00000 n \n";
        pdf += std::to_string(++id) + " 0 obj\n" + object + "\nendobj\n";
    }
    pdf += xref + "trailer\n<< /Size 4 /Root 1 0 R >>\nstartxref\n" +
           std::to_string(pdf.size()) + "\n%%EOF\n";
    std::unique_ptr<poppler::document> doc(poppler::document::load_from_raw_data(pdf.data(), pdf.size()));
    return doc && !doc->is_locked() && doc->pages() == 1 ? 0 : 1;
}
CPP
c++ -std=c++17 "$work/consumer.cc" $(pkg-config --cflags --libs poppler-cpp) -o "$work/consumer"
"$work/consumer"
