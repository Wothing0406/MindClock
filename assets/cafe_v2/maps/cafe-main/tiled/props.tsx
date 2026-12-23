<?xml version="1.0" encoding="UTF-8"?>
<tileset version="1.10" tiledversion="1.11.0" name="props" tilewidth="112" tileheight="40" tilecount="5" columns="0" objectalignment="bottomleft">
 <grid orientation="orthogonal" width="1" height="1"/>
 <tile id="0" type="prop">
  <properties>
   <property name="prop" value="barista_counter"/>
   <property name="anchorX" type="float" value="56"/>
   <property name="anchorY" type="float" value="36"/>
   <property name="solid" type="bool" value="true"/>
   <property name="occlusionClass" value="low"/>
  </properties>
  <image source="images/barista_counter.png" width="112" height="40"/>
  <objectgroup draworder="index" id="2">
   <object id="1" name="footprint" type="footprint" x="4" y="12" width="104" height="28"/>
  </objectgroup>
 </tile>
 <tile id="1" type="prop">
  <properties>
   <property name="prop" value="group_table"/>
   <property name="anchorX" type="float" value="26"/>
   <property name="anchorY" type="float" value="30"/>
   <property name="solid" type="bool" value="true"/>
   <property name="occlusionClass" value="low"/>
  </properties>
  <image source="images/group_table.png" width="52" height="34"/>
  <objectgroup draworder="index" id="2">
   <object id="1" name="footprint" type="footprint" x="4" y="12" width="44" height="20"/>
  </objectgroup>
 </tile>
 <tile id="2" type="prop">
  <properties>
   <property name="prop" value="jukebox"/>
   <property name="anchorX" type="float" value="11"/>
   <property name="anchorY" type="float" value="30"/>
   <property name="solid" type="bool" value="true"/>
   <property name="occlusionClass" value="low"/>
  </properties>
  <image source="images/jukebox.png" width="22" height="32"/>
  <objectgroup draworder="index" id="2">
   <object id="1" name="footprint" type="footprint" x="2" y="18" width="18" height="12"/>
  </objectgroup>
 </tile>
 <tile id="3" type="prop">
  <properties>
   <property name="prop" value="solo_desk"/>
   <property name="anchorX" type="float" value="21"/>
   <property name="anchorY" type="float" value="24"/>
   <property name="solid" type="bool" value="true"/>
   <property name="occlusionClass" value="low"/>
  </properties>
  <image source="images/solo_desk.png" width="42" height="26"/>
  <objectgroup draworder="index" id="2">
   <object id="1" name="footprint" type="footprint" x="3" y="11" width="36" height="14"/>
  </objectgroup>
 </tile>
 <tile id="4" type="prop">
  <properties>
   <property name="prop" value="teacher_desk"/>
   <property name="anchorX" type="float" value="22"/>
   <property name="anchorY" type="float" value="25"/>
   <property name="solid" type="bool" value="true"/>
   <property name="occlusionClass" value="low"/>
  </properties>
  <image source="images/teacher_desk.png" width="44" height="28"/>
  <objectgroup draworder="index" id="2">
   <object id="1" name="footprint" type="footprint" x="3" y="11" width="38" height="16"/>
  </objectgroup>
 </tile>
</tileset>
