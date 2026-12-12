from collections import Counter
from decimal import Decimal
from pathlib import Path
from zipfile import ZipFile
from xml.etree import ElementTree as ET
import csv
import posixpath
import re

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "db" / "data"

MAIN_FILE = DATA_DIR / "food_composition_2023.xlsx"
ERRATA_FILE = DATA_DIR / "food_composition_errata_2026-03-27.xlsx"

SOURCE_VERSION = (
    "日本食品標準成分表（八訂）増補2023年"
    "（2026年3月27日正誤表反映）"
)

NS = {
    "m": "http://schemas.openxmlformats.org/spreadsheetml/2006/main",
    "p": "http://schemas.openxmlformats.org/package/2006/relationships",
}

# Excel列、成分識別子、日本語名、単位
NUTRIENTS = [
    ("J", "PROT-", "たんぱく質", "g"),
    ("M", "FAT-", "脂質", "g"),
    ("S", "FIB-", "食物繊維総量", "g"),
    ("U", "CHOCDF-", "炭水化物", "g"),
    ("X", "NA", "ナトリウム", "mg"),
    ("Y", "K", "カリウム", "mg"),
    ("Z", "CA", "カルシウム", "mg"),
    ("AA", "MG", "マグネシウム", "mg"),
    ("AB", "P", "リン", "mg"),
    ("AC", "FE", "鉄", "mg"),
    ("AD", "ZN", "亜鉛", "mg"),
    ("AE", "CU", "銅", "mg"),
    ("AF", "MN", "マンガン", "mg"),
    ("AH", "ID", "ヨウ素", "μg"),
    ("AI", "SE", "セレン", "μg"),
    ("AJ", "CR", "クロム", "μg"),
    ("AK", "MO", "モリブデン", "μg"),
    ("AL", "RETOL", "レチノール", "μg"),
    ("AM", "CARTA", "α-カロテン", "μg"),
    ("AN", "CARTB", "β-カロテン", "μg"),
    ("AO", "CRYPXB", "β-クリプトキサンチン", "μg"),
    ("AP", "CARTBEQ", "β-カロテン当量", "μg"),
    ("AQ", "VITA_RAE", "レチノール活性当量", "μg"),
    ("AR", "VITD", "ビタミンD", "μg"),
    ("AS", "TOCPHA", "α-トコフェロール", "mg"),
    ("AT", "TOCPHB", "β-トコフェロール", "mg"),
    ("AU", "TOCPHG", "γ-トコフェロール", "mg"),
    ("AV", "TOCPHD", "δ-トコフェロール", "mg"),
    ("AW", "VITK", "ビタミンK", "μg"),
    ("AX", "THIA", "ビタミンB1", "mg"),
    ("AY", "RIBF", "ビタミンB2", "mg"),
    ("AZ", "NIA", "ナイアシン", "mg"),
    ("BA", "NE", "ナイアシン当量", "mg"),
    ("BB", "VITB6A", "ビタミンB6", "mg"),
    ("BC", "VITB12", "ビタミンB12", "μg"),
    ("BD", "FOL", "葉酸", "μg"),
    ("BE", "PANTAC", "パントテン酸", "mg"),
    ("BF", "BIOT", "ビオチン", "μg"),
    ("BG", "VITC", "ビタミンC", "mg"),
    ("BH", "ALC", "アルコール", "g"),
    ("BI", "NACL_EQ", "食塩相当量", "g"),
    ("G", "ENERC_KCAL", "エネルギー", "kcal"),
]

NUMBER_PATTERN = (
    r"[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[Ee][+-]?\d+)?"
)


def column_name(cell_reference):
    match = re.match(r"[A-Z]+", cell_reference)
    return match.group(0)


def normalize_food_code(value):
    value = str(value or "").strip()
    if value.isdigit():
        return value.zfill(5)
    return value


def load_sheet(path, sheet_name):
    """XLSX内の指定シートを標準ライブラリだけで読み込む。"""
    with ZipFile(path) as archive:
        names = archive.namelist()
        shared_strings = []

        if "xl/sharedStrings.xml" in names:
            root = ET.fromstring(archive.read("xl/sharedStrings.xml"))
            shared_strings = [
                "".join(
                    text.text or ""
                    for text in item.findall(".//m:t", NS)
                )
                for item in root.findall("m:si", NS)
            ]

        workbook = ET.fromstring(archive.read("xl/workbook.xml"))
        relationships = ET.fromstring(
            archive.read("xl/_rels/workbook.xml.rels")
        )

        targets = {
            item.attrib["Id"]: item.attrib["Target"]
            for item in relationships
        }

        selected_sheet = None

        for sheet in workbook.findall("m:sheets/m:sheet", NS):
            if sheet.attrib["name"] == sheet_name:
                selected_sheet = sheet
                break

        if selected_sheet is None:
            raise ValueError(
                f"{path.name} にシート {sheet_name!r} がありません"
            )

        relation_id = selected_sheet.attrib[
            "{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id"
        ]

        target = targets[relation_id]
        sheet_path = (
            target.lstrip("/")
            if target.startswith("/")
            else posixpath.normpath(posixpath.join("xl", target))
        )

        root = ET.fromstring(archive.read(sheet_path))
        result = {}

        for row in root.findall(".//m:sheetData/m:row", NS):
            row_number = int(row.attrib["r"])
            cells = {}

            for cell in row.findall("m:c", NS):
                reference = cell.attrib.get("r", "")
                column = column_name(reference)
                cell_type = cell.attrib.get("t")
                value_element = cell.find("m:v", NS)

                if cell_type == "inlineStr":
                    value = "".join(
                        text.text or ""
                        for text in cell.findall(".//m:t", NS)
                    )
                elif value_element is None:
                    continue
                else:
                    value = value_element.text or ""

                    if cell_type == "s":
                        value = shared_strings[int(value)]

                cells[column] = str(value).strip()

            result[row_number] = cells

        return result


def find_identifier_columns(rows):
    """成分識別子の行から識別子と列番号の対応を作る。"""
    header = rows.get(12, {})
    return {
        identifier: column
        for column, identifier in header.items()
    }


def field_to_identifier(field_name):
    """正誤表の項目名を食品成分表の識別子に対応させる。"""
    label = re.sub(r"\s+", "", field_name)

    if "レチノール活性当量" in label:
        return "VITA_RAE"
    if "食物繊維総量" in label:
        return "FIB-"
    if "βクリプトキサンチン" in label:
        return "CRYPXB"
    if "ナイアシン当量" in label:
        return "NE"
    if "ビオチン" in label:
        return "BIOT"
    if "食塩相当量" in label:
        return "NACL_EQ"
    if "利用可能炭水化物" in label:
        if "単糖当量" in label:
            return "CHOAVLM"
        if "質量計" in label:
            return "CHOAVL"
        if "差引き法" in label:
            return "CHOAVLDF-"
    if "炭水化物" in label:
        return "CHOCDF-"
    if "エネルギー" in label:
        if "kcal" in label.lower():
            return "ENERC_KCAL"
        if "kj" in label.lower():
            return "ENERC"
    if "エネルギー" in label and "kj" in label.lower():
        return "ENERC"

    return None


def apply_errata(main_rows, errata_rows):
    """正誤表の本表修正と個別成分修正を反映する。"""
    main_identifier_columns = find_identifier_columns(main_rows)
    food_rows = {
        normalize_food_code(cells.get("B")): cells
        for number, cells in main_rows.items()
        if number >= 13 and cells.get("B") and cells.get("D")
    }

    full_row_count = 0
    field_count = 0
    unresolved = []

    # 正誤表「本表」の完全な訂正行を反映する。
    full_table = errata_rows.get("本表", {})
    errata_identifier_columns = find_identifier_columns(full_table)

    for number, cells in full_table.items():
        if not cells.get("A", "").startswith("正"):
            continue

        code = normalize_food_code(cells.get("C"))
        target = food_rows.get(code)

        if target is None:
            unresolved.append(
                f"本表 行{number}: 食品番号 {code} が見つかりません"
            )
            continue

        if cells.get("E"):
            target["D"] = cells["E"]

        for identifier, errata_column in errata_identifier_columns.items():
            main_column = main_identifier_columns.get(identifier)

            if main_column and errata_column in cells:
                target[main_column] = cells[errata_column]

        full_row_count += 1

    # 正誤表「本表第2章」の個別項目の訂正を反映する。
    chapter_rows = errata_rows.get("本表第2章", {})

    for number, cells in chapter_rows.items():
        if number < 5:
            continue

        code = normalize_food_code(cells.get("C"))
        field_name = cells.get("F", "")
        corrected_value = cells.get("H")

        if not code or corrected_value is None:
            continue

        target = food_rows.get(code)

        if target is None:
            unresolved.append(
                f"本表第2章 行{number}: 食品番号 {code} が見つかりません"
            )
            continue

        if "食品名" in field_name:
            target["D"] = corrected_value
            field_count += 1
            continue

        if "各成分" in field_name or "備考" in field_name:
            continue

        identifier = field_to_identifier(field_name)

        if identifier is None:
            unresolved.append(
                f"本表第2章 行{number}: 未対応項目 {field_name}"
            )
            continue

        main_column = main_identifier_columns.get(identifier)

        if main_column is None:
            unresolved.append(
                f"本表第2章 行{number}: 識別子 {identifier} が見つかりません"
            )
            continue

        target[main_column] = corrected_value
        field_count += 1

    print(f"正誤表の本表全行修正: {full_row_count} 件")
    print(f"正誤表の個別修正: {field_count} 件")

    if unresolved:
        print("\n確認が必要な正誤表項目:")
        for message in unresolved:
            print(f"  - {message}")

    return food_rows


def parse_measurement(raw_value):
    """数値と特殊表記を分け、元の表記を保持する。"""
    raw = (raw_value or "").strip()

    if raw == "":
        return "", "not_listed"

    if raw == "-":
        return "", "not_measured"

    if raw == "Tr":
        return "", "trace"

    if raw == "(Tr)":
        return "", "estimated_trace"

    match = re.fullmatch(
        rf"\(\s*({NUMBER_PATTERN})\s*\)",
        raw
    )
    if match:
        return format(Decimal(match.group(1)), "f"), "estimated"

    match = re.fullmatch(NUMBER_PATTERN, raw)
    if match:
        return format(Decimal(raw), "f"), "reported"

    # 例: 14.0† のような注記付き数値
    match = re.fullmatch(rf"({NUMBER_PATTERN})([†*]+)", raw)
    if match:
        return format(Decimal(match.group(1)), "f"), "annotated"

    # 数値なしの注記記号などは元の文字列だけを残す。
    if raw in {"*", "†"}:
        return "", "annotated"

    return "", "unparsed"


def write_csv(path, headers, rows):
    with path.open("w", newline="", encoding="utf-8") as file:
        writer = csv.DictWriter(file, fieldnames=headers)
        writer.writeheader()
        writer.writerows(rows)


def main():
    if not MAIN_FILE.exists() or not ERRATA_FILE.exists():
        raise FileNotFoundError("食品成分表または正誤表が見つかりません")

    print("Excelファイルを読み込んでいます...")

    main_rows = load_sheet(MAIN_FILE, "表全体")

    errata_rows = {
        "本表": load_sheet(ERRATA_FILE, "本表"),
        "本表第2章": load_sheet(ERRATA_FILE, "本表第2章"),
    }

    food_rows = apply_errata(main_rows, errata_rows)

    foods_output = []
    nutrients_output = []
    status_counts = Counter()

    for code in sorted(food_rows):
        cells = food_rows[code]
        name = cells.get("D", "").strip()

        energy, energy_status = parse_measurement(cells.get("G"))

        if not energy or energy_status not in {"reported", "estimated"}:
            raise ValueError(
                f"エネルギー(kcal)が数値ではありません: {code} {name}"
            )

        protein, _ = parse_measurement(cells.get("J"))
        fat, _ = parse_measurement(cells.get("M"))
        carbohydrate, _ = parse_measurement(cells.get("U"))

        foods_output.append({
            "food_code": code,
            "name": name,
            "energy_kcal_per_100g": energy,
            "protein_g_per_100g": protein,
            "fat_g_per_100g": fat,
            "carbohydrate_g_per_100g": carbohydrate,
            "data_source_version": SOURCE_VERSION,
        })

        for column, nutrient_code, nutrient_name, unit in NUTRIENTS:
            raw_value = cells.get(column, "")
            amount, value_status = parse_measurement(raw_value)

            status_counts[value_status] += 1

            nutrients_output.append({
                "food_code": code,
                "nutrient_code": nutrient_code,
                "nutrient_name": nutrient_name,
                "amount_per_100g": amount,
                "unit": unit,
                "source_value": raw_value,
                "value_status": value_status,
            })

    write_csv(
        DATA_DIR / "foods.csv",
        [
            "food_code",
            "name",
            "energy_kcal_per_100g",
            "protein_g_per_100g",
            "fat_g_per_100g",
            "carbohydrate_g_per_100g",
            "data_source_version",
        ],
        foods_output,
    )

    write_csv(
        DATA_DIR / "food_nutrients.csv",
        [
            "food_code",
            "nutrient_code",
            "nutrient_name",
            "amount_per_100g",
            "unit",
            "source_value",
            "value_status",
        ],
        nutrients_output,
    )

    print("\nCSVの生成が完了しました。")
    print(f"食品数: {len(foods_output)}")
    print(f"栄養素レコード数: {len(nutrients_output)}")
    print("\n栄養素データの状態:")
    for status, count in sorted(status_counts.items()):
        print(f"  {status}: {count}")

    print("\n生成ファイル:")
    print(DATA_DIR / "foods.csv")
    print(DATA_DIR / "food_nutrients.csv")


if __name__ == "__main__":
    main()
