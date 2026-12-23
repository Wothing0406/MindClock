<?xml version="1.0" encoding="UTF-8"?>
<tileset version="1.10" tiledversion="1.11.0" name="props" tilewidth="48" tileheight="34" tilecount="3" columns="0" objectalignment="bottomleft">
 <grid orientation="orthogonal" width="1" height="1"/>
 <tile id="0" type="prop">
  <properties>
   <property name="prop" value="boss_pedestal"/>
   <property name="anchorX" type="float" value="24"/>
   <property name="anchorY" type="float" value="28"/>
   <property name="solid" type="bool" value="true"/>
   <property name="occlusionClass" value="low"/>
  </properties>
  <image source="images/boss_pedestal.png" width="48" height="32"/>
  <objectgroup draworder="index" id="2">
   <object id="1" name="footprint" type="footprint" x="4" y="13" width="40" height="18"/>
  </objectgroup>
 </tile>
 <tile id="1" type="prop">
  <properties>
   <property name="prop" value="quiz_terminal"/>
   <property name="anchorX" type="float" value="10"/>
   <property name="anchorY" type="float" value="16"/>
   <property name="solid" type="bool" value="true"/>
   <property name="occlusionClass" value="low"/>
  </properties>
  <image source="images/quiz_terminal.png" width="20" height="18"/>
  <objectgroup draworder="index" id="2">
   <object id="1" name="footprint" type="footprint" x="2" y="8" width="16" height="10"/>
  </objectgroup>
 </tile>
 <tile id="2" type="prop">
  <properties>
   <property name="prop" value="study_pillar"/>
   <property name="anchorX" type="float" value="9"/>
   <property name="anchorY" type="float" value="31"/>
   <property name="solid" type="bool" value="true"/>
   <property name="occlusionClass" value="low"/>
  </properties>
  <image source="images/study_pillar.png" width="18" height="34"/>
  <objectgroup draworder="index" id="2">
   <object id="1" name="footprint" type="footprint" x="2" y="22" width="14" height="10"/>
  </objectgroup>
 </tile>
</tileset>
